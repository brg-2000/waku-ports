const sendButton = document.createElement("button");
sendButton.textContent = "Synchroniser maintenant";
const sendResult = document.createElement("pre");
sendResult.style.whiteSpace = "pre-wrap";
sendResult.style.overflowWrap = "anywhere";
document.body.append(sendButton,sendResult);
async function bridgeStatus(force=false){
 try { const r=await browser.runtime.sendMessage({type:force?"bridge-sync":"bridge-status"}); sendResult.textContent=JSON.stringify(r,null,2); }
 catch(e){sendResult.textContent=String(e);}
}
sendButton.addEventListener("click",()=>bridgeStatus(true));
bridgeStatus(); setInterval(()=>bridgeStatus(),1000);
