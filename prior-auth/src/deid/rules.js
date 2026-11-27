// Rule-based de-identification, modelled on the HIPAA Safe Harbor identifier list.
//
// This module has no dependencies and runs unchanged in Node and in the browser:
// the server uses it as the authoritative scrub, and the intake form uses it to
// show staff what will be removed before they submit.
//
// It is a safety net, not a guarantee. Regex rules cannot recognise every name.
// See README for the stronger NER providers that can be layered on top.
//
// Every rule runs with the Unicode flag, so names such as José Núñez, O'Brien and
// McDonald are matched whole. Word edges use look-arounds on letters and digits
// instead of \b, which only understands ASCII.

const B = "(?<![\\p{L}\\p{N}_])"; // start of a word
const E = "(?![\\p{L}\\p{N}_])"; // end of a word

// A capitalised name word: O'Brien, McDonald, Garcia-Lopez, José, Núñez. Needs a lower-case letter,
// so acronyms such as MRI or CPT never count as names.
const CAP = "\\p{Lu}[\\p{L}'’]*\\p{Ll}[\\p{L}'’]*(?:-\\p{Lu}[\\p{L}'’]*)*";
// A name word in any case, used only right after an explicit label such as "Patient name:".
const ANYNAME = "\\p{L}[\\p{L}'’]*(?:-\\p{L}[\\p{L}'’]*)*";
const UPPERNAME = "\\p{Lu}{2,}(?:['’-]\\p{Lu}+)*";

const MONTH_TITLE = [
  'Jan(?:uary)?', 'Feb(?:ruary)?', 'Mar(?:ch)?', 'Apr(?:il)?', 'May', 'Jun(?:e)?', 'Jul(?:y)?', 'Aug(?:ust)?',
  'Sep(?:t(?:ember)?)?', 'Oct(?:ober)?', 'Nov(?:ember)?', 'Dec(?:ember)?',
];
// Title case or upper case (EHR banners print MAR, MARCH). Lower case is left alone: "may" is a verb.
const MONTH = `(?:${MONTH_TITLE.join('|')}|${MONTH_TITLE.map((m) => m.toUpperCase().replace(/\(\?:/g, '(?:')).join('|')})`;
const MM = '(?:0?[1-9]|1[0-2])';
const DD = '(?:0?[1-9]|[12]\\d|3[01])';
const YYYY = '(?:1[89]\\d{2}|20\\d{2})';
const ORD = '(?:st|nd|rd|th)?';
// Durations and doses that look like dates: "May 3 weeks", "10-20-30 mg".
const NOT_UNIT =
  '(?!\\s*(?:weeks?|wks?|days?|months?|mos?|years?|yrs?|times|x\\b|mg|mcg|ml|mL|g\\b|units?|sessions?|visits?|hours?|hrs?|%|/10|degrees?))';

// Full dates, in every common written and EHR form. Order matters: longer forms first.
const FULL_DATES = [
  `${YYYY}-${MM}-${DD}`, // 2026-03-14, 1950-3-14
  `${YYYY}[/.]${MM}[/.]${DD}`, // 2026/03/14
  `${MM}[/\\-.]${DD}[/\\-.](?:${YYYY}|\\d{2})(?![/\\-.]\\d)${NOT_UNIT}`, // 03/14/2026, 3-14-26
  `${DD}[/\\-.]${MM}[/\\-.]${YYYY}(?![/\\-.]\\d)`, // 14/03/2026
  `${DD}${ORD}(?:\\s+of)?[\\s\\-]*${MONTH}\\.?[\\s\\-,]*(?:${YYYY}|\\d{2})`, // 14 Mar 2026, 14-MAR-1950, 14MAR1950
  `${MONTH}\\.?\\s*${DD}${ORD},?\\s+${YYYY}`, // March 14, 2026; MAR 14 2026
];
const DATE_ANY = `(?:${FULL_DATES.join('|')})`;

// Common given names that are not also everyday words (so "Will", "May",
// "Grace", "Mark" etc. are deliberately absent to avoid mangling clinical text).
const FIRST_NAMES = [
  'James', 'John', 'Robert', 'Michael', 'William', 'David', 'Richard', 'Joseph', 'Thomas', 'Charles',
  'Christopher', 'Daniel', 'Matthew', 'Anthony', 'Donald', 'Steven', 'Paul', 'Andrew', 'Joshua', 'Kenneth',
  'Kevin', 'Brian', 'George', 'Edward', 'Ronald', 'Timothy', 'Jason', 'Jeffrey', 'Ryan', 'Jacob',
  'Gary', 'Nicholas', 'Eric', 'Jonathan', 'Stephen', 'Larry', 'Justin', 'Scott', 'Brandon', 'Benjamin',
  'Samuel', 'Gregory', 'Alexander', 'Patrick', 'Raymond', 'Dennis', 'Jerry', 'Tyler', 'Aaron', 'Jose',
  'Adam', 'Nathan', 'Henry', 'Douglas', 'Zachary', 'Peter', 'Kyle', 'Walter', 'Ethan', 'Jeremy',
  'Harold', 'Keith', 'Roger', 'Gerald', 'Carlos', 'Juan', 'Luis', 'Miguel', 'Jesus', 'Antonio',
  'Mary', 'Patricia', 'Jennifer', 'Linda', 'Elizabeth', 'Barbara', 'Susan', 'Jessica', 'Sarah', 'Karen',
  'Nancy', 'Lisa', 'Betty', 'Margaret', 'Sandra', 'Ashley', 'Kimberly', 'Emily', 'Donna', 'Michelle',
  'Dorothy', 'Carol', 'Amanda', 'Melissa', 'Deborah', 'Stephanie', 'Rebecca', 'Sharon', 'Laura', 'Cynthia',
  'Kathleen', 'Amy', 'Shirley', 'Angela', 'Helen', 'Anna', 'Brenda', 'Pamela', 'Nicole', 'Emma',
  'Samantha', 'Katherine', 'Christine', 'Debra', 'Rachel', 'Catherine', 'Carolyn', 'Janet', 'Ruth', 'Maria',
  'Heather', 'Diane', 'Virginia', 'Julie', 'Joyce', 'Victoria', 'Olivia', 'Kelly', 'Christina', 'Lauren',
  'Joan', 'Evelyn', 'Judith', 'Megan', 'Cheryl', 'Andrea', 'Hannah', 'Martha', 'Jacqueline', 'Frances',
  'Gloria', 'Teresa', 'Kathryn', 'Sara', 'Janice', 'Julia', 'Sophia', 'Isabella', 'Mia', 'Charlotte',
  'Aisha', 'Fatima', 'Mohammed', 'Muhammad', 'Ahmed', 'Wei', 'Priya', 'Raj', 'Sofia', 'Diego',
  'Jane', 'Joe', 'Mike', 'Bob', 'Tom', 'Jim', 'Dave', 'Steve', 'Chris', 'Matt', 'Tony', 'Kate', 'Katie',
  'Anne', 'Ann', 'Ellen', 'Alice', 'Abigail', 'Amelia', 'Ava', 'Chloe', 'Claire', 'Diana', 'Elena', 'Emilia',
  'Erin', 'Gabriela', 'Irene', 'Jasmine', 'Leah', 'Lucia', 'Lucy', 'Madison', 'Natalie', 'Naomi', 'Nora',
  'Paula', 'Rosa', 'Sophie', 'Tiffany', 'Vanessa', 'Wendy', 'Yolanda', 'Zoe', 'Alan', 'Albert', 'Arthur',
  'Bruce', 'Bryan', 'Caleb', 'Connor', 'Craig', 'Derek', 'Dylan', 'Eugene', 'Evan', 'Fernando', 'Francisco',
  'Gabriel', 'Isaac', 'Ivan', 'Javier', 'Jesse', 'Joel', 'Jorge', 'Julian', 'Liam', 'Logan', 'Lucas', 'Manuel',
  'Marcus', 'Mario', 'Martin', 'Noah', 'Oscar', 'Pedro', 'Philip', 'Phillip', 'Ralph', 'Ricardo', 'Roberto',
  'Russell', 'Sean', 'Shawn', 'Vincent', 'Wayne', 'Omar', 'Ali', 'Hassan', 'Ibrahim', 'Yusuf', 'Mei', 'Hiroshi',
  'Anjali', 'Deepak', 'Sanjay', 'Sunita', 'Nguyen', 'Minh', 'Oluwaseun', 'Chidi', 'Kwame', 'Amara',
  'Fred', 'Ted', 'Ned', 'Tommy', 'Crystal', 'José', 'María', 'Zoë',
];
// Names that are also ordinary lower-case words: only matched when capitalised.
const LOWER_IS_A_WORD = new Set(['carol', 'ruth', 'jasmine', 'bob', 'jesus', 'crystal', 'ali', 'mia', 'wei', 'raj', 'tom', 'sean', 'joe', 'ann', 'mei', 'minh', 'amara', 'ivan', 'rosa', 'nora', 'leah']);
const FIRST_NAMES_LOWER = FIRST_NAMES.map((n) => n.toLowerCase()).filter((n) => !LOWER_IS_A_WORD.has(n));
const FIRST_NAME_SET = new Set(FIRST_NAMES.map((n) => n.toLowerCase()));
// Upper-case forms only for longer names: ALI, MIA and AVA are also clinical abbreviations.
const FIRST = `(?:${FIRST_NAMES.join('|')}|${FIRST_NAMES.filter((n) => n.length >= 4).map((n) => n.toUpperCase()).join('|')}|${FIRST_NAMES_LOWER.join('|')})`;

// Eponymous clinical terms: a "name" followed by one of these is medicine, not a person.
const EPONYM_NEXT =
  'test|sign|signs|splint|collar|maneuver|manoeuvre|protocol|stage|staging|surgery|syndrome|disease|pupil|bar|clamp|classification|' +
  'criteria|score|scale|procedure|repair|reconstruction|fracture|palsy|technique|method|operation|position|view|lesion|node|nodes|' +
  'reflex|phenomenon|rule|rules|incision|retractor|forceps|needle|tube|catheter|brace|boot|cast|graft|flap|approach|ratio|index|' +
  'grade|grading|type|line|lines|body|bodies|cell|cells|disorder|tumor|tumour|ulcer|cyst|block|exercises|regimen|formula|equation';
const EPONYM_AFTER = new RegExp(`^(?:['’]s)?(?:-\\p{L}+)*\\s+(?:\\p{Lu}[\\p{L}'’-]*\\s+)?(?:${EPONYM_NEXT})(?![\\p{L}])`, 'iu');
// A stricter test for guesses made by a named-entity model, which tags eponyms as people and places. Only
// nouns that all but guarantee a clinical term count ("Thomas test", "Epworth score", "Parkinson's disease"),
// optionally after one or two set modifiers ("Ottawa ankle rules", "Glasgow Coma Scale", "Beck Depression
// Inventory"). Everyday words such as "stage", "type", "cast" or "brace" do not count here, because a real
// name can sit right before them ("Okafor stage 3 CKD", "Okafor knee brace").
const EPONYM_STRICT =
  'test|tests|sign|signs|maneuver|manoeuvre|score|scale|criteria|classification|syndrome|disease|phenomenon|palsy|reflex|' +
  'contracture|fracture|procedure|protocol|index|rules|staging|grading|thyroiditis|neuroma|cyst|lymphoma|sarcoma|tumor|tumour|nodes';
const EPONYM_MODIFIER = 'ankle|knee|coma|cognitive|depression|anxiety|disability|balance|sleepiness|naming|rating|mental';
const EPONYM_STRICT_AFTER = new RegExp(
  `^(?:['’]s)?(?:-\\p{L}+)*\\s+(?:(?:(?:${EPONYM_MODIFIER})\\s+){0,2}(?:${EPONYM_STRICT})|(?:(?:${EPONYM_MODIFIER})\\s+){1,2}(?:inventory|assessment|questionnaire))(?![\\p{L}])`,
  'iu'
);
/** True when the text after position `end` shows that the word before it names a clinical term, not a person or place. */
export const isEponymAt = (text, end) => EPONYM_STRICT_AFTER.test(text.slice(end));

// Words that follow "Patient" or "Pt" but are not names.
const NAME_STOP = new Set(
  [
    'has', 'had', 'have', 'is', 'was', 'will', 'with', 'without', 'who', 'reports', 'reported', 'presents', 'presented', 'presenting',
    'failed', 'completed', 'denies', 'denied', 'requires', 'required', 'needs', 'continues', 'continued', 'underwent', 'remains',
    'describes', 'complains', 'experienced', 'tried', 'unable', 'also', 'currently', 'previously', 'the', 'and', 'or', 'in', 'on',
    'at', 'for', 'to', 'of', 'a', 'an', 'education', 'history', 'care', 'safety', 'status', 'portal', 'assessment', 'exam', 'health',
    'id', 'name', 'number', 'services', 'medicare', 'medicaid', 'specific', 'tolerated', 'ambulates', 'diabetic', 'appeals',
    'grievances', 'benefits', 'protection', 'activation', 'male', 'female', 'man', 'woman', 'adult', 'child', 'boy', 'girl', 'infant',
    'toddler', 'teen', 'teenager', 'elderly', 'pediatric', 'new', 'established', 'referred', 'here', 'seen', 'now', 'today', 'not',
    'unknown', 'none', 'n/a', 'na', 'withheld', 'redacted', 'see', 'per', 'as', 'from', 'by', 'states', 'stated', 'notes', 'noted',
    'demographics', 'information', 'info', 'identifier', 'record', 'chart', 'responsibility', 'satisfaction', 'centered', 'centred',
    'reported', 'outcome', 'outcomes', 'experience', 'instructions', 'consent', 'agreement', 'compliance', 'adherence', 'population',
  ]
);
const looksLikeVerbOrAdjective = (w) => !FIRST_NAME_SET.has(w.toLowerCase()) && /(?:ed|ing|ates|izes|ises|ly|ic|ive|ous|ful|less)$/i.test(w);

const US_STATES =
  'AL|AK|AZ|AR|CA|CO|CT|DE|DC|FL|GA|HI|ID|IL|IN|IA|KS|KY|LA|ME|MD|MA|MI|MN|MS|MO|MT|NE|NV|NH|NJ|NM|NY|NC|ND|OH|OK|OR|PA|PR|RI|SC|SD|TN|TX|UT|VT|VA|WA|WV|WI|WY';
// Codes and clinical values that must never be taken for an identifier.
const CLINICAL_CODE = /^(?:\d{5}|\d{4}[FTU]|[A-V]\d{4}|[CTLS]\d{1,2}-[CTLS]?\d{1,2}|[A-TV-Z]\d[0-9A-Z](?:\.[0-9A-Z]{1,4})?)$/;
const UNIT_AFTER = /^\s*(?:IU|copies|cells|cell|\/\s*(?:u|µ|m)?L|\/mm|mg|mcg|ml|mL|units?|ng|pg|mmol|mEq|%)/i;

/**
 * Each rule: { type, re, group?, keep?(m) }.
 *  - `group` redacts only that capture group (keeps a label like "MRN").
 *  - `keep(m)` may veto a match; m.input is the whole text.
 * Earlier rules win when spans overlap.
 */
const RULES = [
  // --- Dates of birth (before generic dates so the whole phrase is typed DOB)
  {
    type: 'DOB',
    re: new RegExp(`${B}(?:DOB|D\\.O\\.B\\.?|date of birth|birth\\s?date|born(?:\\s+on|\\s+in)?)\\s*[:=#]?\\s*(?:${DATE_ANY}|${MONTH}\\.?\\s+${YYYY}|${YYYY})${E}`, 'giu'),
  },

  // --- Contact and network identifiers
  { type: 'EMAIL', re: /[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}(?![\p{L}\p{N}])/giu },
  { type: 'URL', re: /(?<![\p{L}\p{N}])(?:https?:\/\/|www\.)[^\s<>"')]+/giu },
  { type: 'IP', re: /(?<![\p{N}.])(?:\d{1,3}\.){3}\d{1,3}(?![\p{N}.])/gu },
  { type: 'SSN', re: /(?<![\p{N}-])\d{3}-\d{2}-\d{4}(?![\p{N}-])/gu },
  { type: 'SSN', re: /(?<![\p{N}])\d{3} \d{2} \d{4}(?![\p{N}])/gu },
  { type: 'SSN', re: /(?<![\p{L}])(?:SSN|SS#|social security(?: number| no\.?)?)\s*[:#=]?\s*(\d{9})(?![\p{N}])/giu, group: 1 },
  { type: 'PHONE', re: /(?:\+?1[\s.-]?)?(?:\(\d{3}\)\s?|(?<![\p{N}])\d{3}[\s.-])\d{3}[\s.-]\d{4}(?![\p{N}])/gu },
  { type: 'PHONE', re: /(?<![\p{L}])(?:phone|tel|telephone|cell|mobile|call|ph|fax)\.?\s*[:#]?\s*(\d{3}[\s.-]\d{4})(?![\p{N}])/giu, group: 1 },

  // --- Medicare Beneficiary Identifier (11 characters, fixed shape)
  {
    type: 'ID',
    re: /(?<![\p{L}\p{N}])[1-9][AC-HJKMNP-RT-Y][AC-HJKMNP-RT-Y0-9]\d-?[AC-HJKMNP-RT-Y][AC-HJKMNP-RT-Y0-9]\d-?[AC-HJKMNP-RT-Y]{2}\d{2}(?![\p{L}\p{N}])/giu,
  },

  // --- Labelled record / plan / account numbers. Strong labels take any value with a digit.
  {
    type: 'ID',
    re: /(?<![\p{L}])(?:MRN|MR\s*#|medical record|member|subscriber|policy|account|acct|medicaid|MBI|HICN|ins\.|health plan|beneficiary|ID|DEA|license|licence|NPI|passport|driver'?s license|DL)\.?\s*(?:#|no\.?|num(?:ber)?|id)?\s*[:#=]?\s*((?=[A-Z0-9-]*\d)[A-Z0-9][A-Z0-9-]{2,})(?![\p{L}\p{N}])/giu,
    group: 1,
    keep: (m) => !CLINICAL_CODE.test(m[1].toUpperCase()) && !UNIT_AFTER.test(m.input.slice(m.index + m[0].length)),
  },
  // Words that also start ordinary clinical phrases ("Plan: 6-week trial"): the value must be 5+ characters
  // and not a duration, year or clinical code.
  {
    type: 'ID',
    re: /(?<![\p{L}])(?:plan|insurance|medicare|chart|claim)\.?\s*(?:(?:#|no\.|num(?:ber)?|id)\s*[:=]?|[:=])?\s*((?=[A-Z0-9-]*\d)[A-Z0-9][A-Z0-9-]{4,})(?![\p{L}\p{N}])/giu,
    group: 1,
    keep: (m) =>
      !CLINICAL_CODE.test(m[1].toUpperCase()) &&
      !/^(?:19|20)\d{2}$/.test(m[1]) &&
      !/^\d+(?:-\d+)*-?(?:weeks?|wks?|days?|months?|mos?|sessions?|visits?|x|st|nd|rd|th)$/i.test(m[1]) &&
      !UNIT_AFTER.test(m.input.slice(m.index + m[0].length)),
  },
  // Weak labels need an explicit "#", "no." or "number": "group # 12345", "case number 2201".
  {
    type: 'ID',
    re: /(?<![\p{L}])(?:group|case|auth(?:orization)?|reference|ref|certificate|device|serial|patient|pt|visit|encounter|accession|specimen)\.?\s*(?:#|no\.|num(?:ber)?|id)\s*[:=]?\s*((?=[A-Z0-9-]*\d)[A-Z0-9][A-Z0-9-]{2,})(?![\p{L}\p{N}])/giu,
    group: 1,
    keep: (m) => !CLINICAL_CODE.test(m[1].toUpperCase()),
  },

  // --- Dates (Safe Harbor keeps the year only)
  { type: 'DATE', re: new RegExp(`${B}${DATE_ANY}${E}`, 'gu') },
  { type: 'DATE', re: new RegExp(`${B}${DD}${ORD}\\s+(?:of\\s+)?${MONTH}${E}`, 'gu') },
  { type: 'DATE', re: new RegExp(`${B}${MONTH}\\.?\\s+${DD}${ORD}${E}(?!\\s*[/:])${NOT_UNIT}`, 'gu') },
  { type: 'DATE', re: new RegExp(`${B}${MONTH}\\.?,?\\s+(?:of\\s+)?${YYYY}${E}`, 'gu') },
  {
    // "seen on 3/14", "MRI 3/14 showed" - month/day with no year, only when the context says it is a date
    type: 'DATE',
    re: new RegExp(
      `${B}(?:on|since|dated?|from|until|through|seen|visit(?:ed)?|admitted|discharged|scheduled(?:\\s+for)?|MRI|CT|PET|X-?ray|XR|imaging|labs?|surgery|procedure|injection|EMG|echo|ECG|EKG)\\s+(${MM}/${DD})(?![\\p{N}/])(?!\\s*(?:strength|pain|scale))`,
      'giu'
    ),
    group: 1,
  },

  // --- Geography smaller than a state
  {
    type: 'ADDRESS',
    re: new RegExp(
      `${B}\\d{1,6}\\s+(?:[NSEW]\\.?\\s+)?(?:(?:${CAP}|\\d{1,3}(?:st|nd|rd|th))\\s+){1,3}(?:Street|St|Avenue|Ave|Road|Rd|Boulevard|Blvd|Lane|Ln|Drive|Dr|Court|Ct|Way|Place|Pl|Terrace|Ter|Circle|Cir|Highway|Hwy|Parkway|Pkwy)${E}\\.?(?:,?\\s*(?:Apt|Apartment|Suite|Ste|Unit|#)\\.?\\s*[A-Za-z0-9-]+)?`,
      'gu'
    ),
  },
  { type: 'ADDRESS', re: /(?<![\p{L}])P\.?\s?O\.?\s+Box\s+\d+(?![\p{N}])/giu },
  { type: 'ZIP', re: new RegExp(`${B}${CAP},\\s*(?:${US_STATES}),?\\s+(\\d{5}(?:-\\d{4})?)(?![\\p{N}])`, 'gu'), group: 1 },
  { type: 'ZIP', re: /(?<![\p{L}])zip(?:\s*code)?\s*[:#=]?\s*(\d{5}(?:-\d{4})?)(?![\p{N}])/giu, group: 1 },

  // --- Ages 90 and over
  {
    type: 'AGE90',
    re: /(?<![\p{N}.°])(?<!(?<![\p{L}])(?:temp|temperature|tmax|T)\s*:?\s*)(?:9\d|1[0-4]\d)(?=\s*-?\s*(?:years?|yrs?|y\/o|y\.o\.?|yo)(?![\p{L}])|\s*(?:yo|y\/o)?\s*[MF](?![\p{L}°]))/giu,
  },
  { type: 'AGE90', re: /(?<![\p{L}])(?:age|aged|pt is|patient is)\s*[:=]?\s*(9\d|1[0-4]\d)(?![\p{N}]|\.\d)(?!\s*(?:%|mg|kg|lbs?|cm|in|ft|\/|bpm|mmHg))/giu, group: 1 },
  {
    type: 'AGE90',
    re: /(?<![\p{L}])(?:ninety|one hundred)(?:[\s-]+(?:and\s+)?(?:one|two|three|four|five|six|seven|eight|nine))?(?=[\s-]+(?:years?|yrs?|y\/o|yo)(?![\p{L}]))/giu,
  },

  // --- Names
  // After a title: "Dr. Patel", "MRS. SMITH", "dr. smith". Without a period the title must be capitalised.
  {
    type: 'NAME',
    re: new RegExp(
      `${B}(?:(?:[Mm][Rr][Ss]?|[Mm][Ss]|[Mm][Xx]|[Dd][Rr]|[Pp][Rr][Oo][Ff]|[Mm][Ii][Ss][Ss])\\.\\s*${ANYNAME}|(?:Mr|Mrs|Ms|Miss|Mx|Dr|Prof)\\s+${CAP})(?:\\s+\\p{Lu}\\.)?(?:\\s+(?:${CAP}|${UPPERNAME}))?${E}`,
      'gu'
    ),
    keep: (m) => !EPONYM_AFTER.test(m.input.slice(m.index + m[0].length)),
  },
  // After an explicit label with a separator: "Patient name: SMITH, JOHN", "Pt: jane doe", "name is O'Brien".
  {
    type: 'NAME',
    re: new RegExp(
      `${B}(?:patient(?:['’]s)?\\s+name|pt\\.?\\s+name|patient|pt|name|member\\s+name|subscriber(?:\\s+name)?|guarantor|insured(?:\\s+name)?|caregiver)\\s*(?:[:=]|\\s+is\\s+|\\s+named\\s+)\\s*(${ANYNAME}(?:\\s*,\\s*${ANYNAME}|\\s+\\p{L}\\.|\\s+${ANYNAME}){0,3})`,
      'giu'
    ),
    group: 1,
    trim: true,
    labelled: true,
  },
  // After a softer label with no separator, a capitalised name: "Patient John Smith has", "wife Maria".
  {
    type: 'NAME',
    re: new RegExp(
      `${B}(?:[Pp]atient(?:['’]s)?|[Pp]t\\.?|[Mm]ember|[Ss]ubscriber|[Gg]uarantor|[Ss]pouse|[Mm]other|[Ff]ather|[Dd]aughter|[Ss]on|[Ww]ife|[Hh]usband|[Cc]aregiver)\\s+(${CAP}(?:\\s+\\p{Lu}\\.)?(?:\\s+${CAP})?)${E}`,
      'gu'
    ),
    group: 1,
    keep: (m) => {
      const words = m[1].split(/\s+/);
      return !words.some((w) => NAME_STOP.has(w.toLowerCase())) && !looksLikeVerbOrAdjective(words[0]) && !EPONYM_AFTER.test(m.input.slice(m.index + m[0].length));
    },
  },
  // "Smith, John" and "DOE, JANE": surname, comma, known given name.
  {
    type: 'NAME',
    re: new RegExp(`${B}(?:${CAP}|${UPPERNAME}),\\s*${FIRST}(?:\\s+\\p{Lu}\\.)?${E}`, 'gu'),
    keep: (m) => !NAME_STOP.has(m[0].split(',')[0].toLowerCase()),
  },
  // A known given name, plus a following surname if there is one.
  {
    type: 'NAME',
    re: new RegExp(`${B}${FIRST}${E}(?:\\s+\\p{Lu}\\.)?(?:\\s+(?:${CAP}|${UPPERNAME}|\\p{Ll}[\\p{L}'’-]+))?${E}`, 'gu'),
    keep: (m) => {
      const rest = m.input.slice(m.index + m[0].length);
      if (EPONYM_AFTER.test(rest)) return false;
      // "Ann Arbor stage": the eponym follows the surname we just took.
      const words = m[0].split(/\s+/);
      if (words.length > 1 && EPONYM_AFTER.test(m.input.slice(m.index + words[0].length))) return false;
      // A lower-case given name is only trusted when a lower-case surname-like word follows ("jane doe").
      if (!isCapitalised(words[0])) return words.length > 1 && !NAME_STOP.has(words[1].toLowerCase()) && !looksLikeVerbOrAdjective(words[1]);
      return true;
    },
    trim: true,
  },

  // --- Catch-alls: long bare numbers and mixed letter-digit IDs are almost never clinical values
  { type: 'ID', re: /(?<![\p{L}\p{N}])[A-Z]{1,4}\d{6,}(?![\p{L}\p{N}])/gu },
  {
    type: 'ID',
    re: /(?<![\p{L}\p{N}-])(?=[A-Z0-9]{8,}(?![\p{L}\p{N}]))(?=[A-Z0-9]*\d[A-Z0-9]*\d)(?=[A-Z0-9]*[A-Z])[A-Z0-9]{8,}(?![\p{L}\p{N}])/gu,
  },
  {
    type: 'ID',
    re: /(?<![\p{L}\p{N}.,])\d{7,}(?![\p{N}.,])/gu,
    keep: (m) => !UNIT_AFTER.test(m.input.slice(m.index + m[0].length)) && !/NDC\s*#?:?\s*$/i.test(m.input.slice(Math.max(0, m.index - 10), m.index)),
  },
];

export const TYPE_LABELS = {
  NAME: 'name',
  DOB: 'date of birth',
  DATE: 'date',
  AGE90: 'age 90+',
  PHONE: 'phone/fax',
  EMAIL: 'email',
  SSN: 'SSN',
  ID: 'ID number',
  ADDRESS: 'address',
  ZIP: 'ZIP code',
  URL: 'URL',
  IP: 'IP address',
};

const isUpper = (w) => w === w.toUpperCase() && w !== w.toLowerCase();
const isCapitalised = (w) => w[0] === w[0].toUpperCase() && w[0] !== w[0].toLowerCase();

/**
 * For "Patient name: John Smith presents with…" or "Pt: O'Brien, knee pain": keep only the words that
 * belong to the name. Words after the first must match its case; after a comma only a given name
 * ("Last, First") or an upper-case word in an upper-case name continues it; lower-case names stop at two words.
 */
function trimNameSpan(text, start, end, labelled = false) {
  const chunk = text.slice(start, end);
  const words = [...chunk.matchAll(/[^\s,]+/gu)];
  let last = null;
  let first = null;
  for (const [i, w] of words.entries()) {
    const bare = w[0].replace(/[.'’]+$/u, '');
    if (NAME_STOP.has(bare.toLowerCase())) break;
    if (first) {
      const afterComma = /,/.test(chunk.slice(words[i - 1].index + words[i - 1][0].length, w.index));
      if (afterComma) {
        // After an explicit label, "Okafor, Chinwe" is a name in Last, First order: take one given name.
        const given = labelled ? isCapitalised(bare) && !looksLikeVerbOrAdjective(bare) : FIRST_NAME_SET.has(bare.toLowerCase()) || (isUpper(first) && isUpper(bare));
        if (!given) break;
        last = w;
        const next = words[i + 1];
        if (next && /^\p{L}\.$/u.test(next[0])) last = next; // middle initial
        break;
      } else {
        if (/^\p{L}\.$/u.test(w[0])) { last = w; continue; } // middle initial
        const caseBreak = isUpper(first) ? !isUpper(bare) : isCapitalised(first) ? !isCapitalised(bare) : i >= 2 || isCapitalised(bare);
        if (caseBreak && !(labelled && i === 1)) break;
        if (looksLikeVerbOrAdjective(bare)) break;
      }
    } else {
      first = bare;
    }
    last = w;
  }
  if (!last) return null;
  return [start, start + last.index + last[0].length];
}

/** Find identifier spans in `text` using the built-in rules. */
export function findSpans(text) {
  const spans = [];
  RULES.forEach((rule, priority) => {
    const flags = rule.re.flags.includes('d') ? rule.re.flags : rule.re.flags + 'd';
    const re = new RegExp(rule.re.source, flags);
    let m;
    while ((m = re.exec(text)) !== null) {
      if (m[0].length === 0) {
        re.lastIndex++;
        continue;
      }
      if (rule.keep && !rule.keep(m)) continue;
      let [start, end] = rule.group ? m.indices[rule.group] : m.indices[0];
      if (rule.trim) {
        const trimmed = trimNameSpan(text, start, end, rule.labelled);
        if (!trimmed) continue;
        [start, end] = trimmed;
      }
      spans.push({ type: rule.type, start, end, priority });
    }
  });
  return spans;
}

/** Drop overlapping spans: lowest priority number wins, then the longer span. */
export function resolveSpans(spans) {
  const ordered = [...spans].sort(
    (a, b) => (a.priority ?? 0) - (b.priority ?? 0) || b.end - b.start - (a.end - a.start)
  );
  const kept = [];
  for (const s of ordered) {
    if (s.end <= s.start) continue;
    if (kept.some((k) => s.start < k.end && k.start < s.end)) continue;
    kept.push(s);
  }
  return kept.sort((a, b) => a.start - b.start);
}

/** A name span that stops inside a word would leave part of the name behind: widen it to the whole word. */
function widenToWords(text, spans) {
  return spans.map((s) => {
    if (s.type !== 'NAME') return s;
    let { start, end } = s;
    while (end < text.length && /[\p{L}'’-]/u.test(text[end])) end++;
    while (start > 0 && /[\p{L}'’]/u.test(text[start - 1])) start--;
    return { ...s, start, end };
  });
}

/** Ranges covered by phrases the clinic has said must never be removed (e.g. "Bruce protocol"). */
function protectedRanges(text, allow = []) {
  const ranges = [];
  for (const phrase of allow) {
    const p = String(phrase || '').trim();
    if (p.length < 2) continue;
    const re = new RegExp(`(?<![\\p{L}\\p{N}])${p.replace(/[.*+?^${}()|[\]\\]/g, '\\$&').replace(/\s+/g, '\\s+')}(?![\\p{L}\\p{N}])`, 'giu');
    let m;
    while ((m = re.exec(text)) !== null) ranges.push([m.index, m.index + m[0].length]);
  }
  return ranges;
}

/** Replace resolved spans with [TYPE] tokens. */
export function applySpans(text, spans) {
  let out = '';
  let cursor = 0;
  const counts = {};
  for (const s of spans) {
    out += text.slice(cursor, s.start) + `[${s.type}]`;
    cursor = s.end;
    counts[s.type] = (counts[s.type] || 0) + 1;
  }
  out += text.slice(cursor);
  return { text: out, counts, total: spans.length };
}

/**
 * Rule-based scrub. Returns { text, counts, total, spans }.
 * extraSpans come from an external detector; options.allow lists phrases that are never removed.
 */
export function scrub(text, extraSpans = [], options = {}) {
  const input = String(text ?? '');
  const keep = protectedRanges(input, options.allow);
  let spans = widenToWords(input, resolveSpans([...extraSpans, ...findSpans(input)]));
  spans = resolveSpans(spans.map((s, i) => ({ ...s, priority: i })));
  if (keep.length) {
    // Cut the protected phrase out of any span that touches it, and keep the rest redacted, so protecting
    // "MRS" can never release the name after it.
    const pieces = [];
    for (const s of spans) {
      let parts = [[s.start, s.end]];
      for (const [a, b] of keep) {
        parts = parts.flatMap(([x, y]) => (b <= x || y <= a ? [[x, y]] : [[x, Math.min(y, a)], [Math.max(x, b), y]].filter(([p, q]) => q > p)));
      }
      for (const [x, y] of parts) if (/[\p{L}\p{N}]/u.test(input.slice(x, y))) pieces.push({ ...s, start: x, end: y });
    }
    spans = pieces.sort((a, b) => a.start - b.start);
  }
  return { ...applySpans(input, spans), spans };
}
