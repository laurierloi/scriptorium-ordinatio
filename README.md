# scriptorium-ordinatio

The Scriptorium in which [Ordinatio](https://github.com/laurierloi/ordinatio) itself is designed, built and
reviewed: its rules, templates and skills, two agents for the work, and one that dreams.

| Agent | Does | Cannot |
| --- | --- | --- |
| `agent:worker` | Any work, in any order: requirements, stories, code, tests, and proposals for specifications | Change specifications, rules or skills, or promote anything |
| `agent:reviewer` | Reviews what someone else made | Change anything but reviews, audits, its own notes and proposals, or see others' session notes |
| `agent:dreamer` | Reads across all shared documents and proposes what to use, improve or structure | Change anything but proposals and `dreams/`, or see private texts |

How an agent works is up to the agent. Two things are fixed, in
[accepting-changes.md](packs/scriptorium-ordinatio/seed/team/rules/accepting-changes.md): a person accepts every
change, and sensitive changes get a security review. A stored record of the work and other reviews are suggestions. Each document names its author in
`owner`, so you can see that a review came from the reviewer.

> **Early software.** The [Ordinatio README](https://github.com/laurierloi/ordinatio#readme) lists what is
> not tested yet.

## Start

Build `ord` from the Ordinatio repository, then:

    git clone https://github.com/laurierloi/scriptorium-ordinatio
    ord init ~/Drive/Scriptorium --config scriptorium-ordinatio --as user:laurierloi
    ord apply
    ord sync --watch

Write a requirement or a user story:

    ord new requirement "<title>" --domain team
    ord new story "<title>" --domain team

Give an agent its folder:

    ord mount ord-work /tmp/work --as agent:worker
    ord mount ord-review /tmp/review --as agent:reviewer

An agent asks for what it may not do itself, such as putting a rule in force, and you decide:

    ord request "<why>" -- promote <proposal> --to canonical --type rule --path rules/<name>.md
    ord request "<why>" -- restore <document>     # or share, unshare
    ord approve                                  # for you: what waits, and how to say yes or no

One agent can go through the requests with you in a chat and approve after your yes, with the skill in `deploy/helper/`
of the Ordinatio repository. It then has your rights, so read
[what that means](https://github.com/laurierloi/ordinatio/blob/main/docs/decisions.md#work-of-agents) first.

`ord mount` keeps an agent from mistakes, not from your files. For an agent that reads texts from
outside, use the container in `deploy/agent/` of the Ordinatio repository.

Let the dreamer read across everything once, with Claude Code or another program:

    ord dream --with <checkout of ordinatio>

This is the same for every Scriptorium with `packs/scriptorium-base`. Another one adapts it with its own
`roles/dreamer.yaml`: what to read, what to look for and how many dreams.

`./check.sh <path of ord>` starts everything in a throwaway folder and checks the limits above.

## Skills

There are two, in the usual `<name>/SKILL.md` format, so that an agent sees only a name and a
description until it needs the rest. Claude Code looks for them in `.claude/skills`:

    cd /tmp/work && mkdir .claude && ln -s ../skills .claude/skills

- `working-in-scriptorium`: how work is stored, traced and accepted.
- `writing-skills`: whether a skill is worth having, and how to find out.

The simplest thing that works comes first: a clear command or template, then a prompt, then a skill, then a role. Each step
has to be needed, and a test shows that. So `ord dream` has a prompt in `roles/dreamer.yaml` and no skill: agents found
the same things without one. [evals/](evals/README.md) has the
tasks, the program that compares them, and the results.

## Which texts reach a cloud model

The agents run on a cloud service, and `identities/iam.yaml` says so (`approved_cloud`). They see
only documents with `model_policy: approved_cloud`, which `domains/team.yaml` makes the default here.
`private/`, `inbox/mobile/` and `refs/` stay `local_only`. To keep one more document away from
them, write `model_policy: local_only` into it.

Documents saved before this change still say `model_policy: local_only`. The agents see one again
when you change that line and run `ord sync`. For the rules, skills and project documents:

    cd ~/Drive/Scriptorium/files/team
    grep -rl --null '^model_policy: local_only$' rules skills project | xargs -0 perl -pi -e 's/^model_policy: local_only$/model_policy: approved_cloud/'
    ord sync

## Contents

- `identities/iam.yaml`: people and agents. Add yourself or others here.
- `packs/scriptorium-ordinatio`: templates, slices and rules for building Ordinatio.
- `evals/`: compares sets of skills with each other and with having none.
- `seed/`: the design specification, with neutral names in its examples. It starts
  out as a document in every new instance.
- `packs/scriptorium-base`: general folder rules and the default crew.

Both packs are copies from the Ordinatio repository. After changing one, run
`ord pack update --config .` and commit the new `scriptorium.lock`.

The agents that these files describe are rights and views, not running programs: start
your own agent in the mounted folder.

## License

Copyright 2026 Laurier Loiselle. Licensed under the [Apache License 2.0](LICENSE).
