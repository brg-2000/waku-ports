pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import M3Shapes
import Celeste.Config
import Celeste.I18n
import qs.components
import qs.components.controls
import qs.components.effects
import qs.services
import "CalendarHelpers.js" as CalendarHelpers

CustomMouseArea {
    id: root

    required final property ScreenState screenState

    property date selectedDate: new Date()
    readonly property string selectedKey: selectedDate.getFullYear() + "-" + (selectedDate.getMonth()+1) + "-" + selectedDate.getDate()
    readonly property var selectedEvents: agendaMonth.details[selectedKey] || []
    onNonAnimCurrMonthChanged: resetSelection()
    onNonAnimCurrYearChanged: resetSelection()
    function resetSelection() {
        const now = new Date();
        selectedDate = now.getFullYear() === nonAnimCurrYear && now.getMonth() === nonAnimCurrMonth ? now : new Date(nonAnimCurrYear, nonAnimCurrMonth, 1);
    }
    function eventTime(e) {
        if (e.allDay) return "Toute la journée";
        const start = Qt.formatTime(new Date(e.start), "HH:mm");
        return e.end-e.start <= 1 ? start : start + " – " + Qt.formatTime(new Date(e.end), "HH:mm");
    }
    readonly property var agendaMonth: Agenda.month(currYear, currMonth)
    final property date currentDate: screenState.dashboardDate
    readonly final property int currMonth: currentDate.getMonth()
    readonly final property int currYear: currentDate.getFullYear()
    readonly final property int nonAnimCurrMonth: screenState.dashboardDate.getMonth()
    readonly final property int nonAnimCurrYear: screenState.dashboardDate.getFullYear()

    readonly final property int animDirection: screenState.dashboardDate > currentDate ? -1 : 1
    final property real animTranslate
    final property real animOpacity: 1

    function onWheel(event: WheelEvent): void {
        if (event.angleDelta.y > 0)
            screenState.dashboardDate = new Date(nonAnimCurrYear, nonAnimCurrMonth - 1, 1);
        else if (event.angleDelta.y < 0)
            screenState.dashboardDate = new Date(nonAnimCurrYear, nonAnimCurrMonth + 1, 1);
    }

    anchors.left: parent.left
    anchors.right: parent.right
    implicitHeight: inner.implicitHeight + inner.anchors.margins * 2

    acceptedButtons: Qt.MiddleButton
    onClicked: root.screenState.dashboardDate = new Date()

    Anim {
        id: trOutAnim

        running: false
        target: root
        property: "animTranslate"
        to: Tokens.padding.extraLarge * root.animDirection
        type: Anim.FastSpatial
    }

    Behavior on currentDate {
        SequentialAnimation {
            ParallelAnimation {
                ScriptAction {
                    script: Qt.callLater(() => trOutAnim.start())
                }
                Anim {
                    target: root
                    property: "animOpacity"
                    to: 0
                    type: Anim.FastEffects
                }
            }
            ScriptAction {
                script: {
                    trOutAnim.complete();
                    root.animTranslate = Tokens.padding.extraLarge * -root.animDirection;
                }
            }
            PropertyAction {}
            ParallelAnimation {
                Anim {
                    target: root
                    property: "animTranslate"
                    to: 0
                    type: Anim.DefaultSpatial
                }
                Anim {
                    target: root
                    property: "animOpacity"
                    to: 1
                    type: Anim.DefaultEffects
                }
            }
        }
    }

    ColumnLayout {
        id: inner

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.extraSmall

        RowLayout {
            id: monthNavigationRow

            Layout.fillWidth: true
            spacing: Tokens.spacing.extraSmall

            IconButton {
                isRound: true
                icon: "chevron_left"
                type: IconButton.Text
                font: Tokens.styled("icon", "small", { weight: Font.Bold })
                padding: Tokens.padding.small
                onClicked: root.screenState.dashboardDate = new Date(root.nonAnimCurrYear, root.nonAnimCurrMonth - 1, 1)
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                implicitWidth: monthYearDisplay.implicitWidth + Tokens.padding.large * 2
                implicitHeight: monthYearDisplay.implicitHeight + Tokens.padding.extraSmall * 2

                StateLayer {
                    color: Colours.palette.m3primary
                    radius: pressed ? Tokens.rounding.small : height / 2
                    disabled: {
                        const now = new Date();
                        return root.nonAnimCurrMonth === now.getMonth() && root.nonAnimCurrYear === now.getFullYear();
                    }
                    onClicked: root.screenState.dashboardDate = new Date()

                    Behavior on radius {
                        Anim {
                            type: Anim.DefaultEffects
                        }
                    }
                }

                StyledText {
                    id: monthYearDisplay

                    opacity: root.animOpacity
                    transform: Translate {
                        x: root.animTranslate
                    }

                    anchors.centerIn: parent
                    text: grid.title
                    color: Colours.palette.m3primary
                    font: Tokens.styled("title", "small", { capitalisation: Font.Capitalize })
                }
            }

            IconButton {
                isRound: true
                icon: "chevron_right"
                type: IconButton.Text
                font: Tokens.styled("icon", "small", { weight: Font.Bold })
                padding: Tokens.padding.small
                onClicked: root.screenState.dashboardDate = new Date(root.nonAnimCurrYear, root.nonAnimCurrMonth + 1, 1)
            }
        }

        StyledText {
            Layout.fillWidth: true
            text: Agenda.status + (root.agendaMonth.skipped ? " — " + root.agendaMonth.skipped + " entrées non traitées" : "")
            font: Tokens.font.body.small
            wrapMode: Text.Wrap
        }

        DayOfWeekRow {
            id: daysRow

            Layout.fillWidth: true
            locale: grid.locale

            delegate: StyledText {
                required final property var model

                horizontalAlignment: Text.AlignHCenter
                text: CalendarHelpers.dayName(model)
                font: Tokens.styled("body", "small", { weight: Font.Medium })
                color: CalendarHelpers.weekendColour(model, Colours.palette.m3tertiary, Colours.palette.m3onSurface)
            }
        }

        Item {
            Layout.fillWidth: true
            implicitHeight: grid.implicitHeight

            opacity: root.animOpacity
            transform: Translate {
                x: root.animTranslate
            }

            MonthGrid {
                id: grid

                month: root.currMonth
                year: root.currYear

                anchors.fill: parent

                spacing: Tokens.px(3)
                locale: Tr.locale

                delegate: Item {
                    id: dayItem

                    required final property var model

                    implicitWidth: implicitHeight
                    implicitHeight: text.implicitHeight + Tokens.padding.small

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: Tokens.px(4)
                        height: width
                        radius: width / 2
                        color: Agenda.markerColor
                        visible: !!root.agendaMonth.days[dayItem.model.date.getFullYear() + "-" + (dayItem.model.date.getMonth() + 1) + "-" + dayItem.model.date.getDate()]
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: "transparent"
                        radius: Tokens.px(5)
                        border.width: 1
                        border.color: Colours.palette.m3primary
                        visible: root.selectedKey === dayItem.model.date.getFullYear() + "-" + (dayItem.model.date.getMonth()+1) + "-" + dayItem.model.date.getDate()
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: dayItem.model.month === grid.month
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.selectedDate = dayItem.model.date
                    }
                    StyledText {
                        id: text

                        anchors.centerIn: parent

                        horizontalAlignment: Text.AlignHCenter
                        text: CalendarHelpers.dateText(grid.locale, dayItem.model)
                        color: CalendarHelpers.dateColour(dayItem.model, Colours.palette.m3tertiary, Colours.palette.m3onSurfaceVariant)
                        opacity: CalendarHelpers.dateOpacity(dayItem.model, grid.month)
                        font: Tokens.font.body.small
                    }
                }
            }

            MaterialShape {
                id: todayIndicator

                readonly final property Item todayItem: CalendarHelpers.findToday(grid)
                final property Item today

                onTodayItemChanged: {
                    if (todayItem)
                        today = todayItem;
                }

                x: today ? today.x + (today.width - implicitWidth) / 2 : 0
                y: today ? today.y - Tokens.padding.extraSmall - 1 : 0

                implicitSize: CalendarHelpers.todaySize(today, Tokens.padding.extraSmall)
                shape: MaterialShape.Sunny

                clip: true
                color: Colours.palette.m3primary

                opacity: todayItem ? 1 : 0

                Colouriser {
                    x: -todayIndicator.x
                    y: -todayIndicator.y

                    implicitWidth: grid.width
                    implicitHeight: grid.height

                    source: grid
                    sourceColor: Colours.palette.m3onSurface
                    colorizationColor: Colours.palette.m3onPrimary
                }
            }
        }
        StyledText {
            Layout.fillWidth: true
            text: Qt.formatDate(root.selectedDate, "dd/MM/yyyy") + " — " + root.selectedEvents.length + " RDV affichés"
            font: Tokens.font.title.small
        }
        StyledText {
            Layout.fillWidth: true
            visible: root.selectedEvents.length === 0
            text: "Aucun rendez-vous identifié"
            font: Tokens.font.body.small
        }
        Flickable {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(eventColumn.implicitHeight, Tokens.px(120))
            visible: root.selectedEvents.length > 0
            contentHeight: eventColumn.implicitHeight
            contentWidth: width
            clip: true
            Column {
                id: eventColumn
                width: parent.width
                spacing: Tokens.px(5)
                Repeater {
                    model: root.selectedEvents
                    delegate: Column {
                        required property var modelData
                        width: eventColumn.width
                        StyledText {
                            width: parent.width
                            text: parent.modelData.title
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                            font: Tokens.font.body.small
                        }
                        StyledText {
                            width: parent.width
                            text: root.eventTime(parent.modelData)
                            color: Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.body.small
                        }
                    }
                }
            }
        }
        TextButton {
            Layout.alignment: Qt.AlignHCenter
            text: "Google Agenda"
            onClicked: Qt.openUrlExternally("https://calendar.google.com/")
        }
    }
}
