# Agentic Workflow for a Real Business Process: Email Triage & Reply Agent

> Evaluate → Design → Prototype → Stress-test an AI agent built with **n8n**, **Gemini** and **MongoDB**, with a human approval gate before anything is sent.

![Workflow design](diagrams/workflow.png)


## Visual summary

| | |
|---|---|
| ![Chatbot vs worker](docs/images/06-chatbot-vs-worker.png) | ![Agent-fit scores](docs/images/05-agent-fit-scores.png) |

**n8n canvas (illustrative layout; replace with your real screenshot `screenshots/01-workflow-canvas.png`):**
![n8n canvas](docs/images/01-n8n-canvas-mockup.png)

**Approval email the human receives:**
![Approval email](docs/images/02-approval-email-mockup.png)

**Audit log in MongoDB:**
![MongoDB log](docs/images/03-mongodb-log-mockup.png)

**Stress test, before vs after the safeguard:**
![Stress test](docs/images/04-stress-test-before-after.png)

> The images in `docs/images/` are illustrative mockups generated for this README. Real screenshots from your own n8n run belong in `screenshots/`.

## Table of contents
1. [Overview](#1-overview)
2. [Part 1: Workers, not chatbots](#2-part-1--workers-not-chatbots)
3. [Part 2: Is this a job for an agent?](#3-part-2--is-this-a-job-for-an-agent)
4. [Part 3: Workflow design on paper](#4-part-3--workflow-design-on-paper)
5. [Part 4: The n8n prototype](#5-part-4--the-n8n-prototype)
6. [Part 5: Stress test and safeguards](#6-part-5--stress-test-and-safeguards)
7. [How to run it](#7-how-to-run-it)
8. [Repository structure](#8-repository-structure)
9. [Limitations and future work](#9-limitations-and-future-work)

## 1. Overview
| Item | Detail |
|---|---|
| Business process | Triage incoming customer emails and reply to routine ones |
| Agent type | Human-in-the-loop "worker" (classifies, drafts, logs; a human approves before sending) |
| Tools | n8n (Docker), Google Gemini API, MongoDB (local), SMTP email |
| Human checkpoint | n8n **Wait** node + approval email (Approve / Reject links) |
| Safeguards | Input validation, LLM-output parsing fallback, confidence gate, category gate, draft-length check, audit log |

## 2. Part 1: Workers, not chatbots

### 2.1 The manual task
A small business or freelancer receives 20-50 emails a day through a contact form or shared inbox. Each one is read, judged (a new inquiry, a support problem, a billing matter or spam), a reply is typed, the reply is sent, and the contact is noted in a sheet or database. It is repetitive and the typing is nearly identical for most emails, yet it needs enough judgment that a simple template rule fails. It takes roughly 3-5 minutes per email, and replies get slower when the inbox backs up.

### 2.2 Same task, built twice
**A) Chatbot Q&A.** I paste an email into Claude/ChatGPT and ask: *"What kind of email is this and what should I reply?"*
Result: a good paragraph of advice and maybe a draft. Nothing else happens. I still have to copy the text, open my email client, send it, and update the log. The chatbot is only **advice on demand**.

**B) Worker (n8n).** The same email arrives at a webhook. The workflow validates it, classifies it with Gemini, drafts a reply, emails me an approval request, and, only after I click Approve, **sends the reply and writes a log record to MongoDB**.

| Dimension | Chatbot | Worker (agent) |
|---|---|---|
| Trigger | I must ask | Starts by itself on an event |
| Output | Text in a chat window | Real side effects: email sent, DB row written |
| Tools | None | Webhook, LLM, SMTP, MongoDB |
| Memory/state | Lost when I close the tab | Logged in a database |
| Failure mode | A bad answer I can ignore | A bad *action* that cannot be undone, so it needs guardrails |
| Human role | Does the work | Reviews and approves |

**Key difference:** a chatbot answers; a worker acts. Acting is where the value is and also where the risk is, which is why Parts 3-5 focus on approval gates and safeguards.

## 3. Part 2: Is this a job for an agent?

### 3.1 My agent-fit criteria (0 = poor, 1 = partial, 2 = strong; max 12)
1. **Multi-step**: more than one step, so a single prompt is not enough
2. **External data/tools**: must touch real systems (email, DB, API)
3. **Repetitive, high volume**: same shape of work over and over
4. **Low cost of error**: a mistake is cheap or recoverable (or can be made so with a gate)
5. **Clear rules and examples**: "good" output can be described
6. **Judgment-light**: no legal, ethical or high-stakes judgment required

Verdict rule: **9-12 = Yes**, 6-8 = only with heavy human control, below 6 = No.

### 3.2 Task A: Customer email triage and reply drafting
| Criterion | Score | Reasoning |
|---|---|---|
| Multi-step | 2 | validate → classify → draft → approve → send → log |
| External tools | 2 | webhook/email, LLM API, SMTP, MongoDB |
| Repetitive/volume | 2 | dozens per day, similar structure |
| Cost of error | 1 | a wrong reply to a customer is embarrassing, but the approval gate makes it recoverable (would be 0 with auto-send) |
| Clear rules | 2 | five categories, tone and length rules, "never promise X" list |
| Judgment-light | 1 | most are routine; billing/complaints are escalated |
| **Total** | **10 / 12** | |

**Verdict: YES**, as a *draft-and-approve* agent (not a fully autonomous one). It is multi-step, tool-heavy and repetitive, and the one real risk (a wrong outgoing message) is removed by a human gate.

### 3.3 Task B (not a fit): Approving vendor payments / payroll corrections
| Criterion | Score | Reasoning |
|---|---|---|
| Multi-step | 2 | check invoice → verify PO → approve → pay |
| External tools | 2 | accounting system, bank portal |
| Repetitive/volume | 1 | moderate volume, many one-off exceptions |
| Cost of error | 0 | money sent to the wrong party or amount is hard or impossible to reverse; fraud risk |
| Clear rules | 1 | policies exist but exceptions are frequent and context-dependent |
| Judgment-light | 0 | needs accountability, fraud awareness and legal/compliance judgment |
| **Total** | **6 / 12** | |

**Verdict: NO.** Even though it has many steps and uses tools, an LLM that can hallucinate or be tricked by a crafted invoice should not decide where money goes. The mistake cost is high, success is not cleanly checkable, and a human must stay *accountable*. At most, an agent could help by *extracting* invoice fields or *flagging* anomalies, and a person would still decide and release the payment.

**Lesson:** "multi-step + uses tools" is not enough. Cost of error and accountability decide whether an agent fits.

## 4. Part 3: Workflow design on paper

![Workflow design](diagrams/workflow.png)

| # | Stage | Who acts | Tool | Decision point |
|---|---|---|---|---|
| T | Trigger: new email arrives | Autonomous | n8n Webhook | n/a |
| 1 | Validate input | Autonomous | Code node | valid sender, subject and body? else log and stop |
| 2 | Classify email | Autonomous | Gemini | inquiry / support / billing / spam / other + confidence |
| 3 | Parse LLM output | Autonomous | Code node | unparseable JSON → confidence 0 → escalate |
| 4 | Draft reply | Autonomous | Gemini | only for inquiry/support with confidence ≥ 0.6 |
| 5 | **Approval request** | **HUMAN** | Email + Wait node | Approve or Reject |
| 6 | Send reply | Autonomous *after approval* | SMTP | only if approved |
| 7 | Audit log | Autonomous | MongoDB | every outcome is recorded |

**Autonomous:** validation, classification, parsing, drafting, logging.
**Needs human approval:** step 5, because no email leaves the system without a person clicking *Approve*. Billing, spam, "other" and low-confidence emails are never auto-drafted and are escalated to a human.

The agent's rules are in [`prompts/agent-system-prompt.md`](prompts/agent-system-prompt.md).

## 5. Part 4: The n8n prototype

Import [`workflow/email-triage-agent.json`](workflow/email-triage-agent.json) into n8n. It has 20 nodes:

`Webhook` → `Validate Input` → `Input Valid?` → `LLM: Classify` → `Parse Classification` → `Auto-draftable?` → `LLM: Draft Reply` → `Prepare Approval Package` → `Email Approver` → **`Wait for Human Decision`** → `Approved?` → `Send Reply` → `Log (MongoDB)`

(The fallback branches also pass through `Set status` and `Log` nodes.)

### Screenshots
Sample placeholder images are included (marked SAMPLE). Replace them with your own screenshots in [`screenshots/`](screenshots/) using the names below (see [`screenshots/CAPTURE_GUIDE.md`](screenshots/CAPTURE_GUIDE.md) for exactly what to capture).

| File | What it shows |
|---|---|
| `01-workflow-canvas.png` | The full workflow on the n8n canvas |
| `02-webhook-input.png` | Test input received by the Webhook node |
| `03-classification-output.png` | Gemini classification JSON after parsing |
| `04-draft-output.png` | The drafted reply |
| `05-approval-email.png` | Approval email with Approve/Reject links |
| `06-wait-node-paused.png` | Execution paused on the Wait node |
| `07-reply-sent.png` | Final email received by the customer |
| `08-mongodb-log.png` | `triage_log` documents in MongoDB |
| `09-stress-test-before.png` | Failure with the bad input before the fix |
| `10-stress-test-after.png` | Graceful handling after the fix |

### End-to-end test data
Realistic test emails are in [`test-data/test_cases.json`](test-data/test_cases.json). Run one with:
```bash
./test-data/send_test.sh happy_path
```
Expected outcome for `happy_path`: classified as `inquiry`, a draft is generated, an approval email arrives, clicking **Approve** sends the reply, and a `status: "sent"` record appears in MongoDB.

## 6. Part 5: Stress test and safeguards

### 6.1 What I tested
| Test input | Case | Expected behaviour |
|---|---|---|
| `edge_missing_email` | no `from_email` | stop, log `invalid_input`, send nothing |
| `edge_empty_body` | empty body | stop, log `invalid_input` |
| `edge_malformed_email` | `"not-an-email"` | stop, log `invalid_input` |
| `edge_ambiguous` | "ok see attached thanks!!" | low confidence → escalate, no draft |
| `billing_low_autonomy` | billing email | never auto-drafted, escalate |

### 6.2 What broke in the first version
The first version had **no validation step and no confidence gate**: the webhook fed whatever it received straight into Gemini.

- With a missing `from_email`, the LLM still classified and drafted a reply, and the workflow only failed at the *send* step with an empty recipient. Time and API calls were wasted and nothing was logged. This is a *fail late and silently* behaviour.
- With an empty or ambiguous body, the model "filled in the gaps" and produced a confident-sounding reply to a message that said nothing, which is the most dangerous failure, because it looks fine.
- If Gemini returned text that was not valid JSON, the Parse step threw an error and the execution died with no record.

> ✏️ **Before publishing:** replace/confirm the bullets above with exactly what *you* observed in your own run, and add the screenshots `09` and `10`. The structure is correct, but your observed behaviour is what makes the report authentic.

### 6.3 Safeguards added
| # | Safeguard | Where | Fixes |
|---|---|---|---|
| 1 | **Input validation** (email regex, non-empty subject, body ≥ 10 chars) | `Validate Input` + `Input Valid?` | garbage input reaching the LLM |
| 2 | **Safe parse fallback**: invalid LLM JSON becomes `category: unknown, confidence: 0` | `Parse Classification` | crash on malformed LLM output |
| 3 | **Confidence + category gate** (inquiry/support and ≥ 0.6) | `Auto-draftable?` | confident replies to ambiguous or sensitive mail |
| 4 | **Draft sanity check** (20-1500 chars) | `Prepare Approval Package` | empty or runaway drafts |
| 5 | **Mandatory human approval** | `Wait for Human Decision` | any unapproved send |
| 6 | **Audit log of every outcome** | MongoDB `triage_log` | silent failures |

### 6.4 Re-test result
After the fix, every edge case ends in a logged status (`invalid_input`, `escalated`, `rejected_by_human` or `sent`). No input can reach the *Send* node without passing validation **and** a human click.

**Lesson learned:** the dangerous failure is not a crash but a *silent wrong action*. Validate before the LLM, treat LLM output as untrusted input, and keep a human gate in front of irreversible actions.

## 7. How to run it
**Prerequisites:** Docker, a Gemini API key (free tier at Google AI Studio), an SMTP account (e.g. Gmail app password), MongoDB running locally.

```bash
# 1. Start n8n
docker run -it --rm --name n8n -p 5678:5678 -v n8n_data:/home/node/.n8n n8nio/n8n

# 2. Open http://localhost:5678 and import workflow/email-triage-agent.json
# 3. Create credentials and select them in the nodes
#    - Header Auth: name = x-goog-api-key, value = <your Gemini key>
#    - SMTP account
#    - MongoDB (connection string from the host, e.g. mongodb://host.docker.internal:27017, database: agent_demo)
# 4. Change fromEmail / toEmail (approver) in the two Email nodes
# 5. Click "Listen for test event" on the Webhook, then:
./test-data/send_test.sh happy_path
```
Use `host.docker.internal` (not `localhost`) when n8n runs in Docker and MongoDB runs on your host.
The model name is set in the two HTTP Request URLs (`gemini-2.5-flash`). Change it if Google retires the model.
**Never commit API keys**; credentials live inside n8n, not in the exported JSON.

## 8. Repository structure
```
.
├── README.md
├── diagrams/            workflow.svg, workflow.png (paper design)
├── workflow/            email-triage-agent.json (importable into n8n)
├── prompts/             agent-system-prompt.md
├── test-data/           test_cases.json, send_test.sh
├── docs/                agent-fit-scorecard.md, stress-test-log.md
├── screenshots/         your n8n captures + CAPTURE_GUIDE.md
├── LICENSE
└── .gitignore
```

## 9. Limitations and future work
- The trigger is a webhook; production would use an IMAP/Gmail trigger.
- The approval links are plain URLs; production should add authentication or use n8n's built-in "send and wait" with a form.
- No retrieval of company knowledge yet, so drafts are generic. A knowledge base (FAQ in MongoDB or a vector store) would improve accuracy.
- Add rate limiting and spam pre-filtering before the LLM call to control cost.
- Track approval rate and edit rate to measure whether the agent actually saves time.

## License
MIT. See [LICENSE](LICENSE).
