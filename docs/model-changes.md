# Changes to the original specification

The original specification was compared with the structure of a real application list.
Only the structure was used. No real companies, contacts or notes are part of this repository.

## Status model

| From | Action | To |
| --- | --- | --- |
| `D` Entwurf | `submit` | `S` Beworben |
| `D` Entwurf | `withdraw` | `W` Nicht weiterverfolgt |
| `S` Beworben | `invite` | `I` Eingeladen |
| `S` Beworben | `reject` | `R` Abgesagt |
| `S` Beworben | `withdraw` | `W` Nicht weiterverfolgt |
| `I` Eingeladen | `invite` | `I` Eingeladen (next round) |
| `I` Eingeladen | `offer` | `O` Angebot (needs a positive interview) |
| `I` Eingeladen | `reject` | `R` Abgesagt |
| `I` Eingeladen | `withdraw` | `W` Nicht weiterverfolgt |

New: status `W` and action `withdraw`. `O`, `R` and `W` are final.

## Application fields (planned for the data model)

| Field | Change |
| --- | --- |
| `submitted_on` | can be entered with `submit`, default is today, must not be in the future |
| `follow_up_on` | new, date for a follow-up |
| `salary_info` | new, salary as stated in the job ad; `salary_expectation` stays separate |
| `source_text` | new, free text next to the category `source` |
| `contact_phone` | new |
| `position_title`, `location` | 120 characters |

## Messages

| No. | Change |
| --- | --- |
| 011 | shortened, because a T100 text has at most 73 characters |
| 014 | new: application date must not be in the future |
| 015 | new: date and type of an interview are mandatory. `field ( mandatory )` only marks the fields on the screen |

## Architecture

The input checks are in `ZCL_YM_APPL_RULES` instead of the behavior pool.
The class needs no database, so its tests run without an SAP system.
Checks that need the database (company exists, unique company name) belong to the RAP layer.

## Fiori prototype on mock data

`npm start` runs the Fiori elements app with a local mock service instead of an SAP system.
Status rules, input checks and message texts come from the transpiled ABAP classes in `/src`.
Everything else that RAP would do (draft, numbering, feature control, storage) is simulated in `/app`.
All companies, contacts and applications are fictional. Changes are lost when the server stops.
The page for companies from the specification is not part of the prototype.

## Verification status

Linted with abaplint (language version Cloud) and tested on Node.js with the abaplint transpiler.
Not yet activated or checked with ATC in an SAP system.
