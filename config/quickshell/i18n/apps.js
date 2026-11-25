.pragma library
.import "apps-files.js" as Files
.import "apps-music.js" as Music
.import "apps-media.js" as Media
// App translations keyed by the English text of tx(es, en)

var strings = Object.assign({}, Files.strings, Music.strings, Media.strings);

var metaLabels = {
    "Container": { es:"Contenedor", zh:"容器", hi:"कंटेनर", pt:"Contêiner", fr:"Conteneur", de:"Container", ja:"コンテナ", ru:"Контейнер" },
    "Duration": { es:"Duración", zh:"时长", hi:"अवधि", pt:"Duração", fr:"Durée", de:"Dauer", ja:"長さ", ru:"Длительность" },
    "Bitrate": { es:"Tasa de bits", zh:"比特率", hi:"बिटरेट", pt:"Taxa de bits", fr:"Débit", de:"Bitrate", ja:"ビットレート", ru:"Битрейт" },
    "Video": { es:"Vídeo", zh:"视频", hi:"वीडियो", pt:"Vídeo", fr:"Vidéo", de:"Video", ja:"ビデオ", ru:"Видео" },
    "Pixels": { es:"Píxeles", zh:"像素", hi:"पिक्सेल", pt:"Pixels", fr:"Pixels", de:"Pixel", ja:"ピクセル", ru:"Пиксели" },
    "Audio": { es:"Audio", zh:"音频", hi:"ऑडियो", pt:"Áudio", fr:"Audio", de:"Audio", ja:"オーディオ", ru:"Аудио" },
    "Subtitles": { es:"Subtítulos", zh:"字幕", hi:"सबटाइटल", pt:"Legendas", fr:"Sous-titres", de:"Untertitel", ja:"字幕", ru:"Субтитры" },
    "Size": { es:"Tamaño", zh:"尺寸", hi:"आकार", pt:"Tamanho", fr:"Taille", de:"Größe", ja:"サイズ", ru:"Размер" },
    "Format": { es:"Formato", zh:"格式", hi:"फ़ॉर्मैट", pt:"Formato", fr:"Format", de:"Format", ja:"フォーマット", ru:"Формат" },
    "Entries": { es:"Entradas", zh:"条目", hi:"प्रविष्टियाँ", pt:"Entradas", fr:"Entrées", de:"Einträge", ja:"エントリ", ru:"Записи" },
    "Uncompressed": { es:"Sin comprimir", zh:"未压缩", hi:"असंपीड़ित", pt:"Sem compressão", fr:"Non compressé", de:"Unkomprimiert", ja:"非圧縮", ru:"Без сжатия" }
};
