.pragma library
function parse(text) {
    const events=[]; let e=null, depth=0;
    for(const line of text.replace(/\r?\n[ \t]/g,'').split(/\r?\n/)) {
        if(line==='BEGIN:VEVENT'){e={};depth=0;continue;}
        if(line==='END:VEVENT'){if(e)events.push(e);e=null;continue;}
        if(!e)continue;
        if(line.startsWith('BEGIN:')){depth++;continue;}
        if(line.startsWith('END:')){depth--;continue;}
        if(depth)continue;
        const i=line.indexOf(':');if(i<0)continue;
        const h=line.slice(0,i).split(';'),k=h.shift();
        if(!e[k])e[k]=[];e[k].push({v:line.slice(i+1),p:h.join(';')});
    }return events;
}
function first(e,k){return e[k]&&e[k][0];}
function val(e,k){const p=first(e,k);return p?p.v:'';}
const DAY=86400000;
const WD=['SU','MO','TU','WE','TH','FR','SA'];
function civil(p){
    if(!p)return null;
    const m=/^(\d{4})(\d\d)(\d\d)(?:T(\d\d)(\d\d)(\d\d)(Z)?)?$/.exec(p.v);
    if(!m)return null;
    const tz=/(?:^|;)TZID="?([^;"]+)"?/.exec(p.p||'');
    const zone=m[7]?'UTC':tz?tz[1]:'local';
    const d=new Date(Date.UTC(+m[1],+m[2]-1,+m[3],+(m[4]||0),+(m[5]||0),+(m[6]||0)));
    if(d.getUTCFullYear()!==+m[1]||d.getUTCMonth()!==+m[2]-1||d.getUTCDate()!==+m[3])return null;
    if(!['UTC','local','Europe/Paris','Africa/Ceuta'].includes(zone))return null;
    if(zone!=='UTC'&&zone!=='local'&&+m[1]<1996)return null;
    return {d:d,zone:zone,allDay:!m[4]};
}
function instant(d,zone){
    if(zone==='UTC')return +d;
    if(zone==='local')return +new Date(d.getUTCFullYear(),d.getUTCMonth(),d.getUTCDate(),d.getUTCHours(),d.getUTCMinutes(),d.getUTCSeconds());
    const y=d.getUTCFullYear();
    const march=new Date(Date.UTC(y,3,0)),oct=new Date(Date.UTC(y,10,0));
    march.setUTCDate(march.getUTCDate()-march.getUTCDay());march.setUTCHours(3);
    oct.setUTCDate(oct.getUTCDate()-oct.getUTCDay());oct.setUTCHours(3);
    // Ambiguous autumn hour uses first occurrence; spring gap uses pre-gap offset.
    return +d-((d>=march&&d<oct)?2:1)*3600000;
}
function stamp(p){const c=civil(p);return c?instant(c.d,c.zone):null;}
function key(d){return d.getFullYear()+'-'+(d.getMonth()+1)+'-'+d.getDate();}
function decodeText(s){return s.replace(/\\([nN,;\\])/g,(_,c)=>c.toLowerCase()==='n'?'\n':c);}
function daysIn(y,m){return new Date(Date.UTC(y,m+1,0)).getUTCDate();}
function midnight(d){return Date.UTC(d.getUTCFullYear(),d.getUTCMonth(),d.getUTCDate());}
function ruleOf(s){const r={};for(const part of s.split(';')){const a=part.split('=');r[a[0]]=a[1];}return r;}
function numbers(s,min,max){if(!s)return [];const a=s.split(',').map(Number);return a.every(n=>Number.isInteger(n)&&n>=min&&n<=max&&n!==0)?a:null;}
function expand(c,r,limit,emit){
    if(Object.keys(r).some(k=>!['FREQ','INTERVAL','COUNT','UNTIL','WKST','BYDAY','BYMONTH','BYMONTHDAY','BYSETPOS'].includes(k)))return false;
    if(!['DAILY','WEEKLY','MONTHLY','YEARLY'].includes(r.FREQ))return false;
    const step=Number(r.INTERVAL||1),count=Number(r.COUNT||Infinity),wk=WD.indexOf(r.WKST||'MO');
    const months=numbers(r.BYMONTH,1,12),md=numbers(r.BYMONTHDAY,-31,31),pos=numbers(r.BYSETPOS,-366,366);
    const by=(r.BYDAY||'').split(',').filter(Boolean).map(x=>/^([+-]?\d+)?(SU|MO|TU|WE|TH|FR|SA)$/.exec(x));
    const until=r.UNTIL?civil({v:r.UNTIL,p:''}):null;
    if(!Number.isInteger(step)||step<1||!(count===Infinity||Number.isInteger(count)&&count>0)||wk<0||!months||!md||!pos||by.some(x=>!x||x[1]&&(!+x[1]||Math.abs(+x[1])>53))||r.UNTIL&&!until)return false;
    if((r.FREQ==='WEEKLY'&&md.length)||(['DAILY','WEEKLY'].includes(r.FREQ)&&by.some(x=>x[1])))return false;
    const s=c.d,sy=s.getUTCFullYear(),sm=s.getUTCMonth(),sd=s.getUTCDate(),clock=+s-midnight(s);
    let n=0;
    function send(d){if(+d<+s)return true;const t=instant(d,c.zone);if(t>=limit)return false;if(until&&(until.zone==='UTC'?t>+until.d:+d>+until.d))return false;if(n>=count)return false;n++;emit(d,t);return n<count;}
    for(let i=0;i<200000;i++){
        let a,b;
        if(r.FREQ==='DAILY'){a=midnight(s)+i*step*DAY;b=a+DAY;}
        else if(r.FREQ==='WEEKLY'){a=midnight(s)-((s.getUTCDay()-wk+7)%7)*DAY+i*step*7*DAY;b=a+7*DAY;}
        else if(r.FREQ==='MONTHLY'){a=Date.UTC(sy,sm+i*step,1);b=Date.UTC(sy,sm+i*step+1,1);}
        else {a=Date.UTC(sy+i*step,0,1);b=Date.UTC(sy+i*step+1,0,1);}
        if(a>limit+2*DAY)return true;
        const candidates=[];
        for(let x=a;x<b;x+=DAY){
            const d=new Date(x),y=d.getUTCFullYear(),m=d.getUTCMonth(),day=d.getUTCDate(),dim=daysIn(y,m);
            if(months.length&&!months.includes(m+1))continue;
            if(r.FREQ==='YEARLY'&&!months.length&&!md.length&&!by.length&&m!==sm)continue;
            if(md.length&&!md.some(v=>v>0?v===day:dim+v+1===day))continue;
            if(by.length&&!by.some(v=>{
                if(WD[d.getUTCDay()]!==v[2])return false;
                if(!v[1])return true;
                let index=day,total=dim;
                if(r.FREQ==='YEARLY'&&!months.length){index=(x-Date.UTC(y,0,1))/DAY+1;total=(Date.UTC(y+1,0,1)-Date.UTC(y,0,1))/DAY;}
                return +v[1]>0?Math.floor((index-1)/7)+1===+v[1]:-(Math.floor((total-index)/7)+1)===+v[1];
            }))continue;
            if(!by.length&&!md.length){if(r.FREQ==='WEEKLY'&&d.getUTCDay()!==s.getUTCDay())continue;if(['MONTHLY','YEARLY'].includes(r.FREQ)&&day!==sd)continue;}
            candidates.push(x+clock);
        }
        const chosen=pos.length?candidates.filter((x,j)=>pos.some(v=>v>0?v===j+1:v===j-candidates.length)):candidates;
        for(const x of chosen)if(!send(new Date(x)))return true;
    }return false;
}
function build(events,year,month){
    const out={},details={},start=new Date(year,month,1),end=new Date(year,month+1,1);let skipped=0;
    const overrides={};
    for(const e of events){const p=first(e,'RECURRENCE-ID'),t=stamp(p);if(p&&t!==null)overrides[val(e,'UID')+'|'+t]=true;}
    function mark(s,t,e,allDay){if(s>=+end||t<=+start)return;let d=new Date(Math.max(s,+start));d.setHours(0,0,0,0);while(d<end&&+d<t){const k=key(d);out[k]=true;if(!details[k])details[k]=[];details[k].push({title:decodeText(val(e,'SUMMARY'))||'(Sans titre)',start:s,end:t,allDay:allDay});d.setDate(d.getDate()+1);}}
    for(const e of events){
        if(val(e,'STATUS')==='CANCELLED')continue;
        const c=civil(first(e,'DTSTART')),ep=first(e,'DTEND'),ec=civil(ep);
        if(!c||ep&&!ec||first(e,'DURATION')||first(e,'RDATE')||first(e,'EXRULE')){skipped++;continue;}
        const s=instant(c.d,c.zone),t=ec?instant(ec.d,ec.zone):s+1;
        const span=c.allDay?(ec?Math.max(1,(+ec.d-+c.d)/DAY):1):0;
        const duration=Math.max(1,t-s);
        const excluded={};let bad=false;
        for(const p of e.EXDATE||[])for(const v of p.v.split(',')){const x=stamp({v:v,p:p.p});if(x===null)bad=true;else excluded[x]=true;}
        if(bad){skipped++;continue;}
        function occurrence(d,x){if(excluded[x]||!first(e,'RECURRENCE-ID')&&overrides[val(e,'UID')+'|'+x])return;mark(x,c.allDay?instant(new Date(+d+span*DAY),c.zone):x+duration,e,c.allDay);}
        const rule=val(e,'RRULE');if(!rule){occurrence(c.d,s);continue;}
        if(!expand(c,ruleOf(rule),+end,occurrence))skipped++;
    }
    for(const k of Object.keys(details))details[k].sort((a,b)=>Number(b.allDay)-Number(a.allDay)||a.start-b.start);
    return {days:out,details:details,skipped:skipped};
}
