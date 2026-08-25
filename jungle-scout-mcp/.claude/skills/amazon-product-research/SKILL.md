---
name: amazon-product-research
description: Research any Amazon product or niche using the Jungle Scout MCP tools — demand, competition, pricing, keywords — and return a sourced verdict on whether it is worth selling. Use whenever the user names a product, niche, category or ASIN and asks whether to sell it, how competitive it is, what it could earn, or asks for product research.
---

# Amazon product research

Turn a product idea into a decision backed by Jungle Scout data.

The user names a product ("collapsible dog bowls", an ASIN, a category). You
return demand, competition, economics and a verdict. Never a data dump — they
want to know whether to sell it.

## Before anything else: find out what tools exist

Tool names differ by Composio toolkit version and by which Jungle Scout plan
the connected account has. Do not assume any specific tool name.

```bash
./scripts/smoke-test.sh
```

That lists the tools the server actually exposes. Map them onto the phases
below by what they do. If the server is unreachable or exposes nothing, run
`./setup.sh` and report what it says — do not silently fall back to guessing
figures from memory.

**A number that did not come from a tool call is not research.** If a phase's
tool is missing, say that phase is unavailable rather than estimating it.

## Phase 1 — Demand

Establish that people are buying, and how many.

- Monthly units and revenue for the top listings
- Trend over the last 12 months, and whether it is seasonal
- Search volume for the main keywords

Seasonality is the trap here. A product averaging 2,000 units/month may sell
6,000 in Q4 and 200 in spring. Report the shape, not just the mean.

## Phase 2 — Competition

Establish whether a new entrant can rank.

- How many sellers, and how concentrated the revenue is
- Review counts of the top 10 — the median matters more than the max
- Rating spread: a category averaging 3.8 stars has room; 4.7 does not
- Whether Amazon itself sells in the category, and whether listings are branded

A niche where the top seller has 40,000 reviews is closed. One where the top
ten sit under 300 is open. Say which this is.

## Phase 3 — Economics

Establish whether the money survives contact with costs.

- Selling price across the top listings
- Amazon fees and FBA cost
- Estimated landed unit cost where the tools support it
- Resulting margin per unit

Flag anything under roughly 25–30% margin: it leaves nothing for advertising,
returns or a price war.

## Phase 4 — Keywords

Establish how a listing would get found.

- Primary keywords with volume and competition
- Long-tail terms with real volume and thin competition — the realistic entry
- Whether the head term is dominated by an established brand

## Phase 5 — Verdict

Lead with the answer, then justify it.

State one of: **worth pursuing**, **worth pursuing with caveats**, or **avoid** —
then the two or three findings that drove it, then the biggest risk.

A useful research report ends with a decision. If the data is genuinely
ambiguous, say so and name the one number that would settle it.

## Reporting

Keep it tight. A table for the numbers, prose for the judgement.

Always state the source of each figure — which tool call produced it — and
flag estimates as estimates. Jungle Scout's sales figures are modelled, not
measured, and a decision to spend thousands on inventory deserves to know
which numbers are inferred.

If the user asks about several products, research each and rank them at the
end. Comparison is usually what they actually wanted.
