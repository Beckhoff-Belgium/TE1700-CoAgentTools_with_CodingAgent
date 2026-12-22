# Introduction to coding agents

A beginner-friendly guide for anyone who needs to get up to speed on coding agents, and on why this template repository exists.

No prior AI knowledge is needed. Each chapter explains one idea in plain words.

## Contents

1. [The big picture](#1-the-big-picture)
2. [LLM: the brain](#2-llm-the-brain)
3. [Coding agent: the brain with hands](#3-coding-agent-the-brain-with-hands)
4. [Tools](#4-tools)
5. [MCP servers](#5-mcp-servers)
6. [Skills](#6-skills)
7. [Agents and sub-agents](#7-agents-and-sub-agents)
8. [Instruction files (AGENTS.md, CLAUDE.md)](#8-instruction-files-agentsmd-claudemd)
9. [Hooks](#9-hooks)
10. [RAG and RAG servers](#10-rag-and-rag-servers)
11. [Putting it all together](#11-putting-it-all-together)
12. [TwinCAT CoAgent vs. a general coding agent](#12-twincat-coagent-vs-a-general-coding-agent)
13. [Why this template repository exists](#13-why-this-template-repository-exists)
14. [Quick start](#14-quick-start)
15. [Safety and good habits](#15-safety-and-good-habits)
16. [Glossary](#16-glossary)

---

## 1. The big picture

A coding agent is an AI assistant that does not only *talk* about your project. It can *work* in it: read files, change files, run commands, and check the result.

You can think of it as a new colleague:

| Part of the colleague | Technical name |
|---|---|
| The brain | LLM (large language model) |
| The hands | Tools |
| The extra connections to other systems | MCP servers |
| The "how we do things here" handbooks | Skills and instruction files |
| The specialists you can ask | Agents / sub-agents |
| The company rules that always apply | Hooks |
| The library they can search | RAG |

The rest of this document explains each part.

---

## 2. LLM: the brain

An **LLM (Large Language Model)** is the AI model behind the agent. Examples: GPT (OpenAI), Claude (Anthropic), Gemini (Google).

In simple words: it is a program trained on huge amounts of text. You give it text, and it writes the most useful continuation. Because it was trained on a lot of code, it can also write and explain code.

Things worth knowing:

- **Prompt**: the text you give the model (your question or task).
- **Context window**: the model's "working memory". It can only look at a limited amount of text at once. Long conversations and big files fill it up. When it is full, old parts are forgotten or summarised.
- **No built-in knowledge of your project.** The model only knows what it learned in training plus what is in its context right now.
- **It can be wrong.** It sometimes says wrong things with great confidence (called "hallucination"). Always review and test the result.
- **It cannot act by itself.** A bare LLM only produces text. It cannot open a file or run a program. That is what the next chapter fixes.

---

## 3. Coding agent: the brain with hands

A **coding agent** is a program that wraps an LLM and gives it tools. Examples: GitHub Copilot (CLI and chat), Anthropic Claude Code, OpenAI Codex.

It works in a loop:

1. You describe a goal ("add a function block that controls a valve").
2. The LLM thinks and decides on a step ("first I need to read the existing code").
3. The agent runs that step with a tool (reads the file).
4. The result goes back to the LLM.
5. Repeat until the goal is reached, then report to you.

This loop is what makes it an *agent*: it plans, acts, looks at the result and corrects itself.

---

## 4. Tools

A **tool** is a single action the agent is allowed to do. Examples:

- read a file
- write or edit a file
- search in files
- run a shell command
- search the web

The LLM does not run the tool itself. It *asks* the agent program to run it, and the agent program (often after asking you for permission) does it and returns the result.

**Permissions matter.** Most agents ask you before doing risky things like running commands or editing files. Read these questions; do not just click "yes" to everything.

---

## 5. MCP servers

**MCP (Model Context Protocol)** is a common standard for connecting an agent to outside systems. It is often described as "USB for AI tools": any agent that speaks MCP can use any MCP server.

An **MCP server** is a small program that offers extra tools to the agent. Examples:

- a server that talks to a database
- a server that talks to GitHub
- a server that talks to a PLC or to the TwinCAT engineering environment

Why it is useful: you build the connection once, and it works in many different coding agents.

How it is set up: usually a config file (here `.mcp.json`) lists the servers and how to start them. The agent starts them and the new tools show up next to its built-in tools.

Two common types:

- **stdio**: the agent starts the program on your machine and talks to it directly.
- **remote (HTTP)**: the agent talks to a server somewhere on the network.

---

## 6. Skills

A **skill** is a folder with a text file (`SKILL.md`) that teaches the agent *how to do one kind of task*. It is like a handbook page: "when you are asked to create an HMI page, follow these steps and these rules".

Key points:

- A skill is just **text** (plus optional scripts or examples). No programming of the agent is needed.
- The agent sees only a short description of each skill. It loads the full text **only when the task matches**. This keeps the context window free.
- Skills can also be **commands that you type** (for example `/kit-sync`). Some skills are marked so that only *you* can start them and the agent cannot.

Skills are the cheapest way to make a general agent good at a special subject.

---

## 7. Agents and sub-agents

An **agent definition** is a file describing a specialist: its name, what it is good at, its instructions and which tools it may use. Examples: a "PLC coder", a "documentation researcher", an "HMI designer".

A main agent can **delegate** to a **sub-agent**. The sub-agent works in its own separate context window on a focused job and returns only the result.

Why this helps:

- The main conversation stays short and clean.
- Each specialist has the right instructions and only the tools it needs.
- Several specialists can work in parallel.

An **orchestrator** is the main agent that decides which specialist gets which job.

---

## 8. Instruction files (AGENTS.md, CLAUDE.md)

These are plain text files at the root of a repository that the agent reads automatically at the start of every session.

- `AGENTS.md`: a common name read by many agents.
- `CLAUDE.md`: read by Claude Code. In this repo it just contains `@AGENTS.md`, meaning "include that file".

Use them for rules that are always true for the project: coding conventions, how to build, what not to touch.

Difference to skills: instruction files are **always loaded**; skills are **loaded on demand**.

---

## 9. Hooks

A **hook** is an automatic action that runs when a certain event happens, for example *before a tool runs*, *after a file is edited*, or *when a session starts*.

Examples:

- after every edit, run a formatter
- before a shell command, block anything dangerous
- when a session starts, print the project status

The important difference: instructions are *requests* the LLM may forget; a hook is *enforced by the program* and always runs. Hooks are the right tool for rules that must never be skipped.

> This toolkit deliberately uses **no hooks**. Syncing only happens when you explicitly start it.

---

## 10. RAG and RAG servers

**RAG (Retrieval-Augmented Generation)** solves this problem: the LLM does not know your documentation, and cannot read thousands of pages at once.

The idea:

1. Your documents are split into small pieces and prepared for searching (an *index*).
2. When a question comes in, a search finds the few most relevant pieces.
3. Only those pieces are given to the LLM together with the question.
4. The LLM answers based on them, ideally with a reference to the source.

A **RAG server** is a service that does steps 1–3 for you. Often it is offered as an MCP server, so the agent just gets a "search the documentation" tool.

Benefits: up-to-date answers, fewer invented facts, and the sources can be checked. It is how an agent can reliably answer questions about, for example, the Beckhoff Information System.

---

## 11. Putting it all together

Example request: *"Create a function block for a valve and show it on an HMI."*

1. The agent reads `AGENTS.md` (project rules).
2. The **orchestrator** splits the job: PLC work and HMI work.
3. It delegates to the **PLC coder sub-agent** and the **HMI designer sub-agent**.
4. They load matching **skills** (how to write TwinCAT code, how to design a screen).
5. They ask the **RAG server** for the correct library documentation.
6. They use **tools** from **MCP servers** to edit the PLC project and build the HMI.
7. A **hook** (if configured) runs a check after each edit.
8. The **LLM** is the thinking part in every one of these steps.

---

## 12. TwinCAT CoAgent vs. a general coding agent

Documentation of the product: [TE1700 TwinCAT 3 CoAgent](https://infosys.beckhoff.com/content/1033/te1700_tc3_coagent/index.html?id=3453588885246152686)

### What is the TwinCAT CoAgent?

The TwinCAT CoAgent (TE1700) is Beckhoff's coding agent that is **built into the TwinCAT engineering environment**. It is made for automation engineering: PLC code, HMI, system configuration.

### What is a general coding agent?

GitHub Copilot, Claude Code and OpenAI Codex are **general purpose**. They are very good at software in common languages and at working in a repository. They know nothing special about TwinCAT unless you teach them.

### Comparison

| Topic | TwinCAT CoAgent | General coding agent (Copilot, Claude Code, Codex) |
|---|---|---|
| Focus | TwinCAT / automation | Any software project |
| Where it lives | Inside the TwinCAT engineering tools | Terminal, editor or website |
| Knowledge of TwinCAT | Built in (specialised agents, skills, documentation search) | Only general training knowledge; can be wrong or outdated for TwinCAT |
| Access to the TwinCAT project | Direct, through its own MCP servers (workbench, ADS, HMI designer) | None by default |
| Documentation | Searches the Beckhoff Information System | Web search or nothing |
| Specialists | Ready-made PLC, HMI, server agents | You create them |
| Model and tooling choice | Chosen and maintained by Beckhoff | You choose the vendor, tools and workflow |
| Strong at | Knowing and operating TwinCAT | Git workflows, code review, scripts, C#/Python/web, CI, big refactorings |
| Updates | With TwinCAT | With the agent vendor |

### Is one better?

No. They are strong in different places:

- The CoAgent knows **TwinCAT** and can **operate** it.
- A general agent knows **software engineering practice** and often fits better into your **existing developer workflow** (pull requests, command line, your company's chosen AI vendor).

The ideal is to have both: the TwinCAT knowledge of the CoAgent inside the agent your team already uses.

---

## 13. Why this template repository exists

### The problem

Teams often already use one general coding agent (for example GitHub Copilot or Claude Code). They then have two unattractive choices:

- Use only the general agent: it lacks TwinCAT knowledge and TwinCAT tools, so results are weaker.
- Use only the CoAgent: it is inside TwinCAT, but you lose your usual agent, workflow and tooling.

### The key fact

The CoAgent has an **open architecture**. Its agents, skills and MCP servers are **plain files and programs** installed with TwinCAT. They are not locked inside a closed box.

That means other agents can use them too.

### The solution: this template

This repository is a ready-made project template that **links the installed TwinCAT CoAgent assets into another coding agent**:

| Imported from the CoAgent installation | Becomes in your agent |
|---|---|
| Agents (PLC coder, HMI designer, researcher...) | Sub-agents of Copilot / Claude Code |
| Skills | Skills of Copilot / Claude Code |
| MCP servers (workbench, ADS, HMI, documentation search / RAG) | MCP tools via `.mcp.json` |
| Orchestrator rules | Managed block in `AGENTS.md` |

Result: your own coding agent gets the TwinCAT specialists, the TwinCAT tools and the TwinCAT documentation search, while you keep the workflow you already know.

### Design rules (why you can trust it)

- **Nothing is installed twice or modified.** The CoAgent installation stays the source of truth. Verbatim copies are kept in `CoAgent\originals\`.
- **You stay in control.** Syncing starts only when *you* type `/kit-sync`. No hooks, no automatic updates, nothing copied before you approve.
- **No guessing.** Tool names are mapped only when the mapping is known. Anything else is dropped and reported as a warning.
- **Only its own files.** The toolkit never overwrites files it did not create.
- **Easy to undo.** `/kit-reset` removes everything a sync produced; `/kit-revert` returns to a git tag you set.
- **Template-friendly.** Every new project starts the same way and the TwinCAT solution goes into `Source\`.

### What it does *not* do

- It does **not** include the CoAgent itself. TE1700 CoAgent must be installed on the machine.
- It does **not** change your TwinCAT project files in `Source\`.
- It does **not** make a general agent equal to the CoAgent in every detail. Some CoAgent tools have no equivalent in the other agent and are dropped with a warning.

---

## 14. Quick start

1. Install TwinCAT with TE1700 CoAgent, PowerShell 7 and command-line Git.
2. Create a new repository from this template. Put your TwinCAT solution in `Source\`.
3. Open the solution in XAE, then start your coding agent (Claude Code or GitHub Copilot) in a terminal at the repo root.
4. If the kit skills are missing, run once:
   `pwsh CoAgent\Invoke-CoAgent.ps1 -Action Bootstrap -AgentHost copilot` (or `claude`), then restart the agent.
5. Type `/kit-sync` in the agent prompt, review what was found, choose what to import, and restart the agent.
6. Ask for something TwinCAT related. Start small and review the result.

More details: [`README.md`](../../README.md), [`toolkit-overview.md`](toolkit-overview.md), [`workflow.md`](workflow.md), [`adapters.md`](adapters.md), [`revert-and-import.md`](revert-and-import.md).

---

## 15. Safety and good habits

- **Review everything.** AI output can look right and be wrong. This is especially important for machine and safety related code.
- **Test before running on real hardware.** Use simulation or a test machine first.
- **Use version control.** Commit before big agent tasks so you can always go back.
- **Give small, clear tasks.** "Add a fault reset to FB_Valve" works better than "improve my project".
- **Give context.** Name the files, the goal and the rules.
- **Read the permission prompts.** Do not approve commands you do not understand.
- **Keep secrets out.** Do not put passwords or keys in prompts, skills or instruction files.

---

## 16. Glossary

| Term | Simple meaning |
|---|---|
| LLM | The AI language model; produces text |
| Prompt | The text you give the model |
| Context window | The model's limited working memory |
| Hallucination | A confident but wrong answer |
| Coding agent | An LLM plus tools, working in a loop |
| Tool | One action the agent can do (read file, run command) |
| MCP | Standard protocol to connect agents to outside systems |
| MCP server | A program that provides extra tools via MCP |
| Skill | A handbook (text) the agent loads when needed |
| Agent / sub-agent | A specialist with its own instructions and tools |
| Orchestrator | The main agent that delegates to specialists |
| AGENTS.md / CLAUDE.md | Always-loaded project rules for the agent |
| Hook | Automatic action tied to an event; always runs |
| RAG | Search relevant documents first, then answer with them |
| RAG server | A service that offers that search, often via MCP |
| TE1700 CoAgent | Beckhoff's TwinCAT-integrated coding agent |
| Host agent | The general agent (Copilot, Claude Code) that receives the CoAgent assets |
