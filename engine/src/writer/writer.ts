// AI writer (step 4): rewrites the template reading's prose with a Claude model, validates it, and
// falls back to the template so a person always gets a reading. The model never chooses a fact,
// time or small thing; it only phrases what the rules decided.
//
// Default model: Claude Sonnet 5.5 (decided by Hitesh 4 Dec 2026, D82, after it won both blind tests:
// 24 of 35, then 27 of 35 days; measured about US$0.009 per reading). Claude Haiku 5.5 (about
// US$0.0007 per reading) stays as the cheaper option to revisit if writer cost grows. The API key
// stays on the server (ANTHROPIC_API_KEY).

import Anthropic from "@anthropic-ai/sdk";
import { zodOutputFormat } from "@anthropic-ai/sdk/helpers/zod";
import { z } from "zod";
import type { DayBrief } from "../rules.ts";
import { applyDraft, draftFrom, factsFrom, guardFrom, type WriterDraft } from "./brief.ts";
import { SYSTEM_PROMPT, userMessage, WRITER_PROMPT_VERSION } from "./prompt.ts";
import { validate } from "./validate.ts";
import { headlineShape } from "../reading.ts";

export const DEFAULT_MODEL = "claude-sonnet-5-5";

const DraftSchema = z.object({
  headline: z.string(),
  under: z.string(),
  notification: z.string(),
  during: z.string(),
  after: z.string(),
  after_day: z.string(),
  parts: z.array(z.object({ id: z.string(), line: z.string() })),
  areas: z.array(z.object({ area: z.string(), text: z.string() })),
});

export interface WriteResult {
  // deno-lint-ignore no-explicit-any
  reading: any;
  meta: {
    model: string; prompt: string; attempts: number; fallback: boolean;
    problems: string[][]; input_tokens: number; output_tokens: number;
    cache_read_tokens: number; cache_write_tokens: number;
  };
}

/** The system prompt as one cached block (5 Dec 2026): it is identical for every reading, so after
 *  the first call within 5 minutes it is read from the cache at a twentieth of the input price.
 *  Works the same inside a Message Batch (best effort). */
const SYSTEM_BLOCKS = [{ type: "text" as const, text: SYSTEM_PROMPT, cache_control: { type: "ephemeral" as const } }];

/** The Messages API request for one reading. Used for live calls and, unchanged, as one request in a
 *  Message Batch (the nightly run, half price). */
export function writerParams(
  brief: DayBrief, templateReading: unknown, model = DEFAULT_MODEL, problems?: string[],
) {
  return {
    model,
    max_tokens: 4000,
    output_config: { effort: "low" as const, format: zodOutputFormat(DraftSchema) },
    system: SYSTEM_BLOCKS,
    messages: [{ role: "user" as const, content: userMessage(factsFrom(brief), draftFrom(templateReading), problems) }],
  };
}

/** Checks a model's JSON answer (for example from a batch result) against the template. Returns the
 *  finished reading, or null with the problems so the caller can retry live or keep the template. */
// deno-lint-ignore no-explicit-any
export function checkOutput(text: string, templateReading: unknown): { reading: any | null; problems: string[] } {
  let out: WriterDraft;
  try {
    out = DraftSchema.parse(JSON.parse(text)) as WriterDraft;
  } catch {
    return { reading: null, problems: ["unparseable output"] };
  }
  const problems = validate(out, draftFrom(templateReading), nameOf(templateReading), guardFrom(templateReading));
  return problems.length ? { reading: null, problems } : { reading: applyDraft(templateReading, out), problems };
}

/** The person's first name, read from the template reading on our side only, so the validator can
 *  reject any output that contains it. It is never sent to the model. */
// deno-lint-ignore no-explicit-any
const nameOf = (templateReading: unknown): string | undefined => (templateReading as any)?.first_name || undefined;

/** One model call. Returns the parsed draft, or null with a reason. */
async function callModel(client: Anthropic, model: string, facts: unknown, draft: WriterDraft, problems?: string[]) {
  const response = await client.messages.parse({
    model,
    max_tokens: 4000,
    output_config: { effort: "low", format: zodOutputFormat(DraftSchema) },
    system: SYSTEM_BLOCKS,
    messages: [{ role: "user", content: userMessage(facts, draft, problems) }],
  });
  const usage = {
    input: response.usage.input_tokens, output: response.usage.output_tokens,
    cacheRead: response.usage.cache_read_input_tokens ?? 0, cacheWrite: response.usage.cache_creation_input_tokens ?? 0,
  };
  if (response.stop_reason === "refusal") return { out: null, reason: "model declined", usage };
  if (response.stop_reason === "max_tokens") return { out: null, reason: "ran out of tokens", usage };
  return { out: response.parsed_output as WriterDraft | null, reason: response.parsed_output ? null : "unparseable output", usage };
}

/** Write one reading. `templateReading` is renderReading's output for the same DayBrief. */
export async function writeReading(
  client: Anthropic, brief: DayBrief, templateReading: unknown, model = DEFAULT_MODEL,
): Promise<WriteResult> {
  const draft = draftFrom(templateReading);
  const facts = factsFrom(brief);
  const name = nameOf(templateReading);
  const meta: WriteResult["meta"] = {
    model, prompt: WRITER_PROMPT_VERSION, attempts: 0, fallback: false, problems: [], input_tokens: 0, output_tokens: 0,
    cache_read_tokens: 0, cache_write_tokens: 0,
  };
  let lastProblems: string[] | undefined;
  for (let attempt = 1; attempt <= 2; attempt++) {
    meta.attempts = attempt;
    try {
      const { out, reason, usage } = await callModel(client, model, facts, draft, lastProblems);
      meta.input_tokens += usage.input;
      meta.output_tokens += usage.output;
      meta.cache_read_tokens += usage.cacheRead;
      meta.cache_write_tokens += usage.cacheWrite;
      const problems = out ? validate(out, draft, name, guardFrom(templateReading)) : [reason!];
      // Never the same headline as yesterday's, times aside (6 Dec 2026).
      if (out && brief.prev_headline && headlineShape(out.headline) === headlineShape(brief.prev_headline)) {
        problems.push("headline reads the same as yesterday_headline; say today's shape in other words");
      }
      meta.problems.push(problems);
      if (problems.length === 0) return { reading: { ...applyDraft(templateReading, out!), writer: meta }, meta };
      lastProblems = problems;
    } catch (err) {
      // Network, rate limit or server errors: the SDK already retried twice. Use the template.
      const msg = err instanceof Anthropic.APIError ? `API error ${err.status}` : String(err);
      meta.problems.push([msg]);
      break;
    }
  }
  meta.fallback = true;
  // deno-lint-ignore no-explicit-any
  return { reading: { ...(templateReading as any), writer: meta }, meta };
}
