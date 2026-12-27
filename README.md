# scriptorium-ordinatio

The Scriptorium in which [Ordinatio](https://github.com/laurierloi/ordinatio) itself is designed, built and
reviewed: its rules, templates, and five agents with separate duties.

| Agent | Does | Cannot |
| --- | --- | --- |
| `agent:specifier` | Writes requirements, specifications and user stories | Change rules or approve anything |
| `agent:builder` | Implements one story, keeps notes, makes proposals | Change a specification, story or decision |
| `agent:verifier` | Tests stories | See the builder's notes |
| `agent:auditor` | Reviews access, sign-in, secrets and delegation | See session notes |
| `agent:steward` | Reviews the architecture against the invariants | See session notes |

Only a person promotes a decision or relaxes an invariant.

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

    ord mount ord-builder /tmp/builder --as agent:builder

`./check.sh <path of ord>` starts everything in a throwaway folder and checks the limits above.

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
- `seed/`: the design specification, with neutral names in its examples. It starts
  out as a document in every new instance.
- `packs/scriptorium-base`: general folder rules and the default crew.

Both packs are copies from the Ordinatio repository. After changing one, run
`ord pack update --config .` and commit the new `scriptorium.lock`.

The agents that these files describe are rights and views, not running programs: start
your own agent in the mounted folder.

## License

Copyright 2026 Laurier Loiselle. Licensed under the [Apache License 2.0](LICENSE).
