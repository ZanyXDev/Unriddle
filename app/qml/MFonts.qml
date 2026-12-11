pragma Singleton
import QtQuick

QtObject {
    property FontLoader buiraFont: FontLoader {
        id: buiraFont
        source: "qrc:/assets/fonts/Buira/Buira.otf"
    }    
    property FontLoader digitalFont: FontLoader {
        id: digitalFont
        source: "qrc:/assets/fonts/681-font.otf"
    }
    property FontLoader nokiaKokiaFont: FontLoader {
        id: nokiaFont
        source: "qrc:/assets/fonts/NokiaKokia.ttf"
    }
    property FontLoader nokiaSansFont: FontLoader {
        id: nokiaSansFont
        source: "qrc:/assets/fonts/nokia-sans-condensed-regular.ttf"
    }
    property FontLoader droidFont: FontLoader {
        id: droidFont
        source: "qrc:/assets/fonts/droidsansmono.ttf"
    }

}
