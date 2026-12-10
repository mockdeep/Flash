import {ensure} from "helpers/ensure";

const MAX_RESULTS = 5;

const ATOMIC_LATIN_SUBSTITUTIONS = new Map<string, string>([
  ["æ", "ae"],
  ["đ", "d"],
  ["ð", "d"],
  ["ħ", "h"],
  ["ł", "l"],
  ["ø", "oe"],
  ["œ", "oe"],
  ["ß", "ss"],
  ["þ", "th"],
]);

interface Match {
  answer: string;
  remaining: number;
  unfinished: number;
}

function normalize(text: string): string {
  let result = text.
    normalize("NFD").
    replace(/\p{Diacritic}/gu, "").
    replace(/['’]/gu, "").
    replace(/\p{P}/gu, " ").
    toLowerCase();
  for (const [from, to] of ATOMIC_LATIN_SUBSTITUTIONS) {
    result = result.split(from).join(to);
  }

  return result.trim();
}

function findPrefixWord(
  answerWords: string[],
  queryWord: string,
  start: number,
): number {
  for (let index = start; index < answerWords.length; index += 1) {
    if (answerWords[index]?.startsWith(queryWord) === true) { return index; }
  }

  return -1;
}

function prefixMatchWords(
  answerWords: string[],
  queryWords: string[],
): string[] | null {
  const matched: string[] = [];
  let start = 0;
  for (const queryWord of queryWords) {
    const index = findPrefixWord(answerWords, queryWord, start);
    if (index === -1) { return null; }
    matched.push(ensure(answerWords[index]));
    start = index + 1;
  }

  return matched;
}

function totalChars(words: string[]): number {
  return words.reduce((sum, word) => {
    return sum + word.length;
  }, 0);
}

function tryMatch(answer: string, queryWords: string[]): Match | null {
  const answerWords = normalize(answer).split(/\s+/u);
  const matchedWords = prefixMatchWords(answerWords, queryWords);
  if (matchedWords === null) { return null; }
  const typed = totalChars(queryWords);
  const unfinished = totalChars(matchedWords) - typed;
  const remaining = totalChars(answerWords) - typed;

  return {answer, remaining, unfinished};
}

function collectMatches(answers: string[], queryWords: string[]): Match[] {
  const matches: Match[] = [];
  for (const answer of answers) {
    const match = tryMatch(answer, queryWords);
    if (match !== null) { matches.push(match); }
  }

  return matches;
}

export function matchAnswers(answers: string[], rawQuery: string): string[] {
  const query = normalize(rawQuery);
  if (query.length === 0) { return []; }
  const queryWords = query.split(/\s+/u);
  const matches = collectMatches(answers, queryWords);
  matches.sort((left, right) => {
    return left.unfinished - right.unfinished ||
      left.remaining - right.remaining;
  });

  return matches.slice(0, MAX_RESULTS).map((match) => {
    return match.answer;
  });
}
