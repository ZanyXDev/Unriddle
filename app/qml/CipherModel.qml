import QtQuick

ListModel {
    id: root
    readonly property bool currentLang: appWnd.isRusMode
    readonly property var phrases: currentLang ? phrasesRus : phrasesEng

    // База исходных строк
    readonly property var phrasesRus: [
        "Каменистый берег северного моря суров, но обладает особой сдержанной красотой.",
        "Удобный чемодан на четырех колесах легко катится по плитке перрона и залам ожидания.",
        "Старый парк с вековыми дубами сохраняет приятную тень и прохладу в летнюю жару.",
        "Дорога вдоль горного серпантина требует от водителя максимальной концентрации на каждом повороте.",
        "Первые лучи солнца пробиваются сквозь густые кроны деревьев, рисуя полосы света на траве.",
        "Небольшой прибрежный городок живет размеренной жизнью и просыпается вместе с рыбацкими лодками.",
        "Закат над морем каждый вечер выглядит по-новому благодаря причудливой форме облаков.",
        "Пешая экскурсия с местным гидом раскрывает секреты зданий, мимо которых туристы обычно проходят мимо.",
        "Горный воздух кажется необыкновенно чистым и сладким после душных городских улиц."
    ]
    readonly property var phrasesEng: [
        "Small steps every day lead to big changes over time.",
        "The only way to do great work is to love what you do.",
        "Life is what happens when you're busy making other plans.",
        "Happiness is not something ready - made. It comes from your own actions.",
        "Dream big, work hard, stay focused, and surround yourself with good people.",
        "Success is not final, failure is not fatal: it is the courage to continue that counts."
    ]

    property int currentIndex: -1
    property string currentText: ""
    // Сигнал, оповещающий об обновлении текста/модели
    signal textUpdated()

    // Вспомогательная проверка: является ли символ буквой разрешенного алгоритма
    function isEnabledLetter(ch) {
        return (currentLang) ? /^[А-ЯЁ]$/.test(ch) :/^[A-Z]$/.test(ch)
    }

    // Генерация случайной перестановки без неподвижных точек (дерранжмент),
    // чтобы ни одна буква не была зашифрована самой собой
    function buildCipherMap(letters) {
        let map = {}
        if (letters.length === 0)
            return map

        let shuffled = letters.slice()
        let valid = false

        while (!valid) {
            // Тасование Фишера — Йетса
            for (let i = shuffled.length - 1; i > 0; i--) {
                const j = Math.floor(Math.random() * (i + 1))
                const tmp = shuffled[i]
                shuffled[i] = shuffled[j]
                shuffled[j] = tmp
            }

            valid = true
            for (let s = 0; s < letters.length; s++) {
                if (letters[s] === shuffled[s]) {
                    valid = false
                    break
                }
            }
        }

        for (let k = 0; k < letters.length; k++) {
            map[letters[k]] = shuffled[k]
        }
        return map
    }

    // Переключение на следующую строку и пересборка модели
    function nextText() {
        if (phrases.length === 0)
            return

        currentIndex = (currentIndex + 1) % phrases.length
        currentText = phrases[currentIndex].toUpperCase()

        // 1. Собираем уникальные буквы из текущей фразы
        let uniqueSet = {}
        for (let i = 0; i < currentText.length; i++) {
            const ch = currentText[i]
            if (isEnabledLetter(ch)) {
                uniqueSet[ch] = true
            }
        }
        const uniqueLetters = Object.keys(uniqueSet)

        // 2. Создаём таблицу подстановки
        const cipherMap = buildCipherMap(uniqueLetters)

        // 3. Очищаем и заполняем ListModel
        clear()
        for (let idx = 0; idx < currentText.length; idx++) {
            const orig = currentText[idx]
            const isLetter = isEnabledLetter(orig)

            append({
                       letterOpen: isLetter ? "" : orig,          // Пробелы и знаки препинания открыты сразу
                       letterCipher: isLetter ? cipherMap[orig] : orig,
                       letterOriginal: orig
                   })
        }

        textUpdated()
    }

    Component.onCompleted: {
        nextText()
    }
}