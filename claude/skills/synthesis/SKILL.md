---
name: synthesis
description: Reassess a decision against the full available history, conflicting evidence and the end-to-end outcome. Use when the user asks for /synthesis, wants a fresh verdict across earlier attempts, or asks how new research changes a plan. For a standalone fact lookup or a summary, answer directly.
---

# synthesis

Give one recommendation that holds up in normal use. Depth applies to the investigation. Keep the answer as short as the user asked.

- `/synthesis` covers the current issue.
- `/synthesis <topic>` follows that issue across the available history, even where it went by another name.
- `/synthesis research [topic]` adds independent external research by agents before the verdict. The same checks below apply.

Stay within the user's scope and stopping point. This skill grants no permission to implement, run experiments, change files or contact anyone.

## Recover the decision

1. Start with the outcome the user originally wanted, who needs it and how they will know it worked. Trace changes to that goal, the reasons for them and the constraints still in force. Separate the user's decisions from suggestions, examples and unanswered questions.
2. Read the full relevant conversation available to you. Follow references from plans, handoffs and summaries to the original requests, artifacts, results and corrections. Check the current state. Identify any missing history that could change the answer and say how it limits the verdict.
3. For each distinct attempt, establish what changed, what stayed fixed, what actually happened and who judged it against which standard. Include failures, rejected options and partial successes. Distinguish an observed failure from a suspected cause. A test that never reached the disputed situation leaves it open.

## Weigh the evidence

Set the criteria from the user's goal before comparing proposals. Give your last answer and the newest finding the same scrutiny as older alternatives. Verify decisive claims against primary sources. Distinguish observations, interpretations and untested assumptions.

In research mode, give agents independent questions, including a search for evidence against the leading explanation. Share the goal and constraints without steering them toward a preferred result. Ask for primary sources, methods, results and limits. If delegation is unavailable, do the research directly and disclose the gap. Check the decisive sources yourself. Count a shared source once, however many agents cite it.

For each new finding, identify which earlier result it supports, contradicts or leaves unexplained. Check whether the task, inputs, human effort and success measure transfer. If results conflict, look for a difference that explains both. Keep unresolved contradictions visible. Recommend retrying a failed approach only if you can identify a concrete change that addresses its failure and a check that would distinguish the retry.

## Follow the outcome end to end

Trace the strongest proposal from the real starting point through each handoff to the person using the result. Check upstream assumptions, downstream effects, who detects and repairs failures, and what the work costs to repeat and maintain. Follow a known failure through the proposed route. Where would it be prevented or caught? Who would act?

Remove the help that will disappear in normal use, including this conversation, hand-picked inputs and unplanned human review. Check whether the result still reaches the user. Reject a local improvement that defeats the overall goal or transfers the work back to someone the solution was meant to spare.

## Challenge and decide

Question the premise, including whether the mechanism is needed at all. Compare the strongest alternative and the current approach under the same criteria. Look for the strongest evidence against your preferred answer. If your view changes, identify the fact or requirement that changed it.

Before answering, check that the recommendation accounts for the most important past failure, survives the real route to use and beats the strongest alternative on a criterion that matters. If an unverified assumption could reverse the decision, label the conclusion provisional and propose the smallest check that would settle it. If the evidence supports keeping the current approach, say so.

Lead with the verdict. Give the decisive evidence, the material tradeoff or gap and what would change your mind. Cite the sources that carry the decision. Leave the full history out of the reply unless requested.
