// Rule-based de-identification, modelled on the HIPAA Safe Harbor identifier list.
//
// This module has no dependencies and runs unchanged in Node and in the browser:
// the server uses it as the authoritative scrub, and the intake form uses it to
// show staff what will be removed before they submit.
//
// It is a safety net, not a guarantee. Regex rules cannot recognise every name.
// See README for the stronger NER providers that can be layered on top.

const MONTH =
  '(?:Jan(?:uary)?|Feb(?:ruary)?|Mar(?:ch)?|Apr(?:il)?|May|Jun(?:e)?|Jul(?:y)?|Aug(?:ust)?|Sep(?:t(?:ember)?)?|Oct(?:ober)?|Nov(?:ember)?|Dec(?:ember)?)';
// "May 3 weeks" / "March 2 sessions" are durations, not dates.
const NOT_UNIT =
  '(?!\\s*(?:weeks?|wks?|days?|months?|mos?|years?|yrs?|times|x\\b|mg|mcg|ml|units?|sessions?|visits?|hours?|hrs?|%|/10))';
const CAP = "[A-Z][a-z'’-]+";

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
];

const NAME_STOP = new Set([
  'Has', 'Had', 'Have', 'Is', 'Was', 'Will', 'With', 'Without', 'Who', 'Reports', 'Reported', 'Presents',
  'Presented', 'Presenting', 'Failed', 'Completed', 'Denies', 'Denied', 'Requires', 'Required', 'Needs',
  'Continues', 'Continued', 'Underwent', 'Remains', 'Describes', 'Complains', 'Experienced', 'Tried',
  'Unable', 'Also', 'Currently', 'Previously', 'The', 'And', 'Or', 'In', 'On', 'At', 'For', 'To', 'Of',
  'Education', 'History', 'Care', 'Safety', 'Status', 'Portal', 'Assessment', 'Exam', 'Health',
  'Id', 'Name', 'Number', 'Services', 'Medicare', 'Medicaid',
]);

/**
 * Each rule: { type, re, group?, keep? }.
 *  - `group` redacts only that capture group (keeps a label like "MRN").
 *  - `keep(match)` may veto a match.
 * Earlier rules win when spans overlap.
 */
const RULES = [
  // --- Dates of birth (before generic dates so the whole phrase is typed DOB)
  {
    type: 'DOB',
    re: new RegExp(
      `\\b(?:DOB|D\\.O\\.B\\.?|date of birth|birth ?date|born(?: on)?)\\s*[:=]?\\s*(?:${MONTH}\\.?\\s+\\d{1,2}(?:st|nd|rd|th)?,?\\s+\\d{4}|\\d{1,2}\\s+${MONTH}\\.?,?\\s+\\d{4}|\\d{4}-\\d{2}-\\d{2}|\\d{1,2}[\\/\\-.]\\d{1,2}[\\/\\-.]\\d{2,4}|\\d{4})`,
      'gi'
    ),
  },

  // --- Contact and network identifiers
  { type: 'EMAIL', re: /\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b/gi },
  { type: 'URL', re: /\b(?:https?:\/\/|www\.)[^\s<>"')]+/gi },
  { type: 'IP', re: /\b(?:\d{1,3}\.){3}\d{1,3}\b/g },
  { type: 'SSN', re: /\b\d{3}-\d{2}-\d{4}\b/g },
  { type: 'SSN', re: /\b(?:SSN|social security(?: number| no\.?)?)\s*[:#=]?\s*(\d{9})\b/gi, group: 1 },
  { type: 'PHONE', re: /(?:\+?1[\s.-]?)?(?:\(\d{3}\)\s?|\b\d{3}[\s.-])\d{3}[\s.-]\d{4}\b/g },

  // --- Labelled record / plan / account numbers
  {
    type: 'ID',
    re: /\b(?:MRN|medical record|member|subscriber|policy|account|acct|patient|chart|group|claim|case|auth(?:orization)?|reference|certificate|license|licence|device|serial|DEA|NPI)\.?\s*(?:#|no\.?|num(?:ber)?|id)?\s*[:#=]?\s*((?=[A-Z0-9-]*\d)[A-Z0-9][A-Z0-9-]{4,})\b/gi,
    group: 1,
  },

  // --- Dates (Safe Harbor keeps the year only)
  { type: 'DATE', re: /\b\d{4}-\d{2}-\d{2}\b/g },
  { type: 'DATE', re: /\b\d{1,2}[\/\-.]\d{1,2}[\/\-.](?:\d{4}|\d{2})\b/g },
  { type: 'DATE', re: /\b(?:0?[1-9]|1[0-2])[\/\-](?:19|20)\d{2}\b/g },
  { type: 'DATE', re: new RegExp(`\\b\\d{1,2}(?:st|nd|rd|th)?\\s+(?:of\\s+)?${MONTH}\\b\\.?(?:,?\\s+\\d{4})?`, 'g') },
  { type: 'DATE', re: new RegExp(`\\b${MONTH}\\b\\.?\\s+\\d{1,2}(?:st|nd|rd|th)?\\b(?!\\s*[\\/:])${NOT_UNIT}(?:,?\\s+\\d{4})?`, 'g') },
  { type: 'DATE', re: new RegExp(`\\b${MONTH}\\b\\.?,?\\s+(?:of\\s+)?(?:19|20)\\d{2}\\b`, 'g') },
  {
    // "seen on 3/14" - month/day with no year, only when the context says it is a date
    type: 'DATE',
    re: /\b(?:on|since|dated?|from|until|through|seen|visit(?:ed)?|admitted|discharged|scheduled(?: for)?)\s+(\d{1,2}\/\d{1,2})\b(?!\s*\/|\s*(?:strength|pain|scale))/gi,
    group: 1,
  },

  // --- Geography smaller than a state
  {
    type: 'ADDRESS',
    re: new RegExp(
      `\\b\\d{1,6}\\s+(?:[NSEW]\\.?\\s+)?(?:(?:${CAP}|\\d{1,3}(?:st|nd|rd|th))\\s+){1,3}(?:Street|St|Avenue|Ave|Road|Rd|Boulevard|Blvd|Lane|Ln|Drive|Dr|Court|Ct|Way|Place|Pl|Terrace|Ter|Circle|Cir|Highway|Hwy|Parkway|Pkwy)\\b\\.?(?:,?\\s*(?:Apt|Apartment|Suite|Ste|Unit|#)\\.?\\s*[A-Za-z0-9-]+)?`,
      'g'
    ),
  },
  { type: 'ADDRESS', re: /\bP\.?\s?O\.?\s+Box\s+\d+\b/gi },
  { type: 'ZIP', re: /\b(?:[A-Z]{2}|[A-Z][a-z]+),?\s+(\d{5}(?:-\d{4})?)\b(?=\s*(?:$|[.,;)\n]))/g, group: 1 },
  { type: 'ZIP', re: /\bzip(?:\s*code)?\s*[:#=]?\s*(\d{5}(?:-\d{4})?)\b/gi, group: 1 },

  // --- Ages 90 and over
  { type: 'AGE90', re: /\b(?:9\d|1[0-4]\d)(?=[\s-]*(?:year|yr|y\/?o\b|y\.o\.))/gi },
  { type: 'AGE90', re: /\b(?:age|aged)\s*[:=]?\s*(9\d|1[0-4]\d)\b/gi, group: 1 },

  // --- Names
  { type: 'NAME', re: new RegExp(`\\b(?:Mr|Mrs|Ms|Miss|Mx|Dr|Prof)\\.?\\s+${CAP}(?:\\s+[A-Z]\\.)?(?:\\s+${CAP})?`, 'g') },
  {
    type: 'NAME',
    re: new RegExp(
      `\\b(?:[Pp]atient(?:'s)?\\s+name|[Nn]ame|[Pp]t\\.?\\s+name|[Pp]atient|[Pp]t\\.?|[Mm]ember|[Ss]ubscriber|[Gg]uarantor|[Ss]pouse|[Mm]other|[Ff]ather|[Dd]aughter|[Ss]on|[Ww]ife|[Hh]usband|[Cc]aregiver)\\s*(?:is|:|=|named|,)?\\s+(${CAP}(?:\\s+[A-Z]\\.)?(?:\\s+${CAP})?)`,
      'g'
    ),
    group: 1,
    keep: (m) => !m[1].split(/\s+/).some((w) => NAME_STOP.has(w)),
  },
  {
    type: 'NAME',
    re: new RegExp(
      `\\b(?:${FIRST_NAMES.join('|')})\\b(?!['’]s\\s+(?:test|sign|disease|syndrome)|\\s+(?:test|sign|splint|collar|maneuver|manoeuvre))(?:\\s+[A-Z]\\.)?(?:\\s+${CAP})?`,
      'g'
    ),
  },

  // --- Catch-alls: long bare numbers and letter-prefixed IDs are almost never clinical values
  { type: 'ID', re: /\b[A-Z]{1,4}\d{6,}\b/g },
  { type: 'ID', re: /\b\d{7,}\b/g },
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
      const [start, end] = rule.group ? m.indices[rule.group] : m.indices[0];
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

/** Rule-only scrub. Returns { text, counts, total, spans }. */
export function scrub(text, extraSpans = []) {
  const input = String(text ?? '');
  const spans = resolveSpans([...extraSpans, ...findSpans(input)]);
  return { ...applySpans(input, spans), spans };
}
