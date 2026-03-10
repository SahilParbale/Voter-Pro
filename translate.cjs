const fs = require('fs');
const https = require('https');

const content = fs.readFileSync('src/contexts/LanguageContext.tsx', 'utf-8').replace(/\r\n/g, '\n');

const enMatch = content.match(/en: \{([\s\S]*?)\n  \},/);
if (!enMatch) {
    console.error("Could not find en dictionary");
    process.exit(1);
}

const enStr = "{" + enMatch[1] + "\n}";
let enObj;
try {
    enObj = eval("(" + enStr + ")");
} catch (e) {
    console.error("Failed to parse enObj", e);
    process.exit(1);
}

const keys = Object.keys(enObj);
const taObj = {};

function translate(text) {
    return new Promise((resolve, reject) => {
        const url = `https://translate.googleapis.com/translate_a/single?client=gtx&sl=en&tl=ta&dt=t&q=${encodeURIComponent(text)}`;
        https.get(url, (res) => {
            let data = '';
            res.on('data', chunk => data += chunk);
            res.on('end', () => {
                try {
                    const parsed = JSON.parse(data);
                    const translatedText = parsed[0].map(x => x[0]).join('');
                    resolve(translatedText);
                } catch (e) {
                    resolve(text);
                }
            });
        }).on('error', (err) => resolve(text));
    });
}

async function run() {
    console.log(`Translating ${keys.length} keys...`);
    const batchSize = 25;
    for (let i = 0; i < keys.length; i += batchSize) {
        process.stdout.write(`\rTranslating ${i}/${keys.length}`);
        const batch = keys.slice(i, i + batchSize);
        await Promise.all(batch.map(async (key) => {
            const translated = await translate(enObj[key]);
            taObj[key] = translated;
        }));
    }
    console.log(`\nTranslation complete.`);

    let taStr = "  ta: {\n";
    for (const key of keys) {
        let val = taObj[key] || '';
        val = val.replace(/'/g, "\\'");
        taStr += `    '${key}': '${val}',\n`;
    }
    taStr += "  }";

    let newContent = content.replace("export type Language = 'en' | 'mr';", "export type Language = 'en' | 'mr' | 'ta';");
    newContent = newContent.replace("return (saved === 'en' || saved === 'mr') ? saved : 'mr';", "return (saved === 'en' || saved === 'mr' || saved === 'ta') ? saved : 'mr';");

    const insertTerm = '};\n\nconst LanguageContext';
    if (newContent.includes(insertTerm)) {
        newContent = newContent.replace(insertTerm, `  },\n${taStr}\n};\n\nconst LanguageContext`);
    } else {
        console.error("Could not find the end of the translations object. Looking for:", insertTerm);
        process.exit(1);
    }

    fs.writeFileSync('src/contexts/LanguageContext.tsx', newContent, 'utf-8');
    console.log("Updated LanguageContext.tsx!");
}

run();
