/// Small hand-authored test dictionary per PRD §19 Task 3 ("先使用小型测试词典...不立即导入大型词典").
/// Not sourced from any existing dictionary product — glosses are written fresh here to sidestep
/// the licensing question the PRD flags in §6.7 ("必须检查版权与再分发许可").
/// This is a stand-in for the real SQLite-backed dictionary (PRD §6.7.1), swapped out later.
public enum StubDictionaryData {
    public static let entries: [DictionaryEntry] = [
        entry("abandon", "verb", "to leave completely and finally", "抛弃；放弃"),
        entry("ability", "noun", "the capacity to do something", "能力"),
        entry("absence", "noun", "the state of being away", "缺席；不在"),
        entry("abundant", "adjective", "existing in large quantities", "丰富的；充裕的"),
        entry("accurate", "adjective", "correct in every detail", "准确的"),
        entry("achieve", "verb", "to successfully complete or attain something", "实现；达成"),
        entry("admire", "verb", "to regard with respect or approval", "钦佩；欣赏"),
        entry("adventure", "noun", "an exciting or unusual experience", "冒险"),
        entry("affection", "noun", "a gentle feeling of fondness", "喜爱；感情"),
        entry("ambiguous", "adjective", "open to more than one interpretation", "模棱两可的"),
        entry("amiable", "adjective", "friendly and pleasant", "和蔼可亲的"),
        entry("anxious", "adjective", "feeling worried or nervous", "焦虑的"),
        entry("apparent", "adjective", "clearly visible or understood", "明显的"),
        entry("appreciate", senses: [
            sense("verb", "to recognize and value something", "欣赏；重视"),
            sense("verb", "to feel grateful for something", "感激；感谢"),
            sense("verb", "to fully understand a situation", "理解；意识到")
        ]),
        entry("arrogant", "adjective", "having an exaggerated sense of importance", "傲慢的"),
        entry("authentic", "adjective", "genuine, not copied or false", "真实的；地道的"),
        entry("awkward", "adjective", "causing embarrassment or difficulty", "尴尬的；笨拙的"),
        entry("bewilderment", "noun", "a feeling of being confused", "困惑；茫然"),
        entry("bizarre", "adjective", "very strange or unusual", "怪异的"),
        entry("brilliant", senses: [
            sense("adjective", "exceptionally clever or talented", "聪颖的；才华横溢的"),
            sense("adjective", "extremely impressive or successful", "极好的；卓越的"),
            sense("adjective", "very bright or vivid", "明亮的；鲜艳的")
        ]),
        entry("candid", "adjective", "truthful and straightforward", "坦率的"),
        entry("cautious", "adjective", "careful to avoid danger or mistakes", "谨慎的"),
        entry("chaos", "noun", "complete disorder and confusion", "混乱"),
        entry("coincidence", "noun", "a remarkable concurrence of events", "巧合"),
        entry("compassion", "noun", "sympathetic concern for others' suffering", "同情；怜悯"),
        entry("comprehend", "verb", "to understand something fully", "理解；领会"),
        entry("conceal", "verb", "to hide something from view", "隐藏；掩盖"),
        entry("confront", "verb", "to face up to a difficult situation", "面对；对抗"),
        entry("corridor", "noun", "a long passage in a building", "走廊"),
        entry("courage", "noun", "the ability to face fear or danger", "勇气"),
        entry("curious", senses: [
            sense("adjective", "eager to know or learn something", "好奇的；求知欲强的"),
            sense("adjective", "strange or unusual", "奇怪的；不寻常的")
        ]),
        entry("deceive", "verb", "to mislead someone deliberately", "欺骗"),
        entry("delicate", senses: [
            sense("adjective", "easily broken or damaged", "易碎的；脆弱的"),
            sense("adjective", "fine, subtle, or carefully made", "精致的；细腻的"),
            sense("adjective", "requiring careful or tactful handling", "棘手的；需要谨慎处理的")
        ]),
        entry("despair", "noun", "the complete loss of hope", "绝望"),
        entry("diligent", "adjective", "showing care and effort in work", "勤奋的"),
        entry("dilemma", "noun", "a difficult choice between two options", "困境；两难"),
        entry("dismay", "noun", "a feeling of concern and disappointment", "沮丧；惊愕"),
        entry("eager", "adjective", "keen to do or have something", "渴望的；热切的"),
        entry("eloquent", "adjective", "fluent and persuasive in speech", "雄辩的；有说服力的"),
        entry("embarrass", "verb", "to cause someone to feel awkward", "使尴尬"),
        entry("endure", "verb", "to suffer something difficult patiently", "忍受；持续"),
        entry("enormous", "adjective", "very large in size", "巨大的"),
        entry("envy", "noun", "a feeling of discontent from another's advantages", "嫉妒"),
        entry("exhausted", "adjective", "drained of energy; very tired", "精疲力竭的"),
        entry("fascinate", "verb", "to attract and hold the interest of", "使着迷"),
        entry("fatigue", "noun", "extreme tiredness", "疲劳"),
        entry("flourish", senses: [
            sense("verb", "to grow or develop successfully", "繁荣；茁壮成长"),
            sense("verb", "to wave or display something dramatically", "挥舞；夸张地展示"),
            sense("noun", "an ornamental curve or decorative gesture", "装饰性曲线；花饰")
        ]),
        entry("fragile", "adjective", "easily broken or damaged", "脆弱的"),
        entry("frantic", "adjective", "wild or distraught with fear or worry", "疯狂的；狂乱的"),
        entry("genuine", "adjective", "truly what it is said to be", "真诚的；真正的"),
        entry("gloomy", "adjective", "dark or dismal; without much hope", "阴沉的；忧郁的"),
        entry("gracious", "adjective", "courteous and kind", "亲切的；和蔼的"),
        entry("hesitate", "verb", "to pause before doing something, from uncertainty", "犹豫"),
        entry("humble", "adjective", "having a modest view of one's own importance", "谦逊的"),
        entry("hypocrite", "noun", "a person who claims virtues they do not have", "伪君子"),
        entry("imminent", "adjective", "about to happen very soon", "即将发生的"),
        entry("inconceivable", "adjective", "not able to be imagined or believed", "不可思议的"),
        entry("inconsequential", "adjective", "not important enough to be worth considering", "无关紧要的"),
        entry("inconspicuous", "adjective", "not noticeable or attracting attention", "不显眼的"),
        entry("inevitable", "adjective", "certain to happen; unavoidable", "不可避免的"),
        entry("inexorable", "adjective", "impossible to stop or persuade otherwise", "不可阻挡的"),
        entry("ingenious", "adjective", "clever, original, and inventive", "巧妙的；有独创性的"),
        entry("integrity", "noun", "the quality of being honest and having strong morals", "正直；诚信"),
        entry("intricate", "adjective", "very complicated or detailed", "复杂的；错综的"),
        entry("jubilant", "adjective", "feeling or expressing great happiness", "欢欣鼓舞的"),
        entry("lament", "verb", "to express sorrow or regret for", "哀悼；悲叹"),
        entry("legitimate", "adjective", "conforming to the law or to rules", "合法的；正当的"),
        entry("lethargic", "adjective", "lacking energy; sluggish", "无精打采的"),
        entry("lucid", "adjective", "clear and easy to understand", "清晰的；明晰的"),
        entry("malicious", "adjective", "intending to do harm", "恶意的"),
        entry("meager", "adjective", "lacking in quantity or quality", "贫乏的；不足的"),
        entry("melancholic", "adjective", "relating to or affected by melancholy", "忧郁的"),
        entry("melancholy", senses: [
            sense("noun", "a deep and lasting sadness", "忧郁；深沉的悲伤"),
            sense("adjective", "sad or causing a thoughtful sadness", "忧郁的；令人伤感的")
        ]),
        entry("melody", "noun", "a sequence of musical notes forming a tune", "旋律"),
        entry("meticulous", "adjective", "showing great attention to detail", "一丝不苟的；细致的"),
        entry("mundane", "adjective", "lacking interest or excitement; ordinary", "平凡的；世俗的"),
        entry("naive", "adjective", "showing a lack of experience or judgment", "天真的"),
        entry("notorious", "adjective", "famous for some bad quality", "臭名昭著的"),
        entry("obsolete", "adjective", "no longer produced or used", "过时的"),
        entry("obstinate", "adjective", "stubbornly refusing to change one's opinion", "固执的"),
        entry("optimistic", "adjective", "hopeful and confident about the future", "乐观的"),
        entry("ordeal", "noun", "a painful or difficult experience", "磨难；煎熬"),
        entry("paradox", "noun", "a statement that seems contradictory but may be true", "悖论"),
        entry("perplex", "verb", "to confuse or puzzle someone", "使困惑"),
        entry("persistent", "adjective", "continuing firmly despite difficulty", "持续的；坚持不懈的"),
        entry("pragmatic", "adjective", "dealing with things sensibly and realistically", "务实的"),
        entry("profound", senses: [
            sense("adjective", "deep in meaning or far-reaching in effect", "深刻的；影响深远的"),
            sense("adjective", "very great or intense", "强烈的；深沉的"),
            sense("adjective", "showing deep knowledge or insight", "渊博的；富有洞察力的")
        ]),
        entry("prosperous", "adjective", "successful in material terms", "繁荣的；富裕的"),
        entry("reluctant", "adjective", "unwilling and hesitant", "不情愿的"),
        entry("relentless", "adjective", "unceasingly intense; not stopping", "无情的；不间断的"),
        entry("resilient", "adjective", "able to recover quickly from difficulties", "有韧性的"),
        entry("reticent", "adjective", "not revealing one's thoughts or feelings readily", "沉默寡言的"),
        entry("rigorous", "adjective", "extremely thorough and careful", "严格的"),
        entry("scarce", "adjective", "insufficient for demand; rare", "稀缺的"),
        entry("serene", "adjective", "calm, peaceful, and untroubled", "宁静的"),
        entry("silence", senses: [
            sense("noun", "a complete absence of sound", "寂静；无声"),
            sense("noun", "a refusal or failure to speak or respond", "沉默；不作回应"),
            sense("verb", "to make someone or something quiet", "使安静；使沉默")
        ]),
        entry("skeptical", "adjective", "not easily convinced; having doubts", "怀疑的"),
        entry("solitude", "noun", "the state of being alone", "独处；孤独"),
        entry("sophisticated", "adjective", "having great knowledge, experience, or refinement", "老练的；复杂的"),
        entry("spontaneous", "adjective", "performed without planning, on impulse", "自发的"),
        entry("stubborn", "adjective", "refusing to change one's mind or position", "固执的"),
        entry("tedious", "adjective", "too long, slow, or dull; tiresome", "乏味的"),
        entry("tentative", "adjective", "not certain or fixed; provisional", "试探性的"),
        entry("thrive", "verb", "to grow or develop well; flourish", "茁壮成长；兴旺"),
        entry("tranquil", "adjective", "free from disturbance; calm", "宁静的"),
        entry("turbulent", "adjective", "characterized by conflict or disorder", "动荡的"),
        entry("ubiquitous", "adjective", "present or found everywhere", "无处不在的"),
        entry("vague", "adjective", "of uncertain or indefinite meaning", "模糊的"),
        entry("versatile", "adjective", "able to adapt to many different functions", "多才多艺的；通用的"),
        entry("vivid", "adjective", "producing powerful feelings or clear images in the mind", "生动的"),
        entry("wary", "adjective", "feeling or showing caution about possible dangers", "谨慎的；警惕的")
    ]

    private static func entry(
        _ headword: String,
        _ partOfSpeech: String,
        _ englishGloss: String,
        _ chineseGloss: String
    ) -> DictionaryEntry {
        DictionaryEntry(
            id: headword,
            headword: headword,
            senses: [
                DictionarySense(
                    partOfSpeech: partOfSpeech,
                    englishGloss: englishGloss,
                    chineseGloss: chineseGloss
                )
            ]
        )
    }

    private static func entry(
        _ headword: String,
        senses: [DictionarySense]
    ) -> DictionaryEntry {
        DictionaryEntry(
            id: headword,
            headword: headword,
            senses: senses
        )
    }

    private static func sense(
        _ partOfSpeech: String,
        _ englishGloss: String,
        _ chineseGloss: String
    ) -> DictionarySense {
        DictionarySense(
            partOfSpeech: partOfSpeech,
            englishGloss: englishGloss,
            chineseGloss: chineseGloss
        )
    }
}
