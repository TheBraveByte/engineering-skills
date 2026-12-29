# Mermaid diagrams

Checked against the syntax pages at [mermaid.js.org](https://mermaid.js.org/intro/), which document version 13.
The examples use long-established syntax, because the site or editor that shows your Markdown may bundle an older
version. Preview every diagram where readers will see it.

## Is a diagram worth drawing?

Write the question it answers first, such as "what happens if the payment times out?". If you cannot, do not draw.

Draw one when the reader must follow several relations at once: branches, loops, three or more participants, or
states with restricted transitions. Skip it when:

- The content is a straight sequence. Use a numbered list.
- It has two boxes and an arrow. Use a sentence.
- It compares options or attributes. Use a table.
- It copies the code structure and will be out of date within a week.
- It needs a paragraph to explain how to read it.

The evidence supports being selective. Larkin and Simon argue that diagrams help by placing information that is
used together in one place, which reduces searching, and that a diagram that fails to do so may not help at all
([1987](https://doi.org/10.1111/j.1551-6708.1987.tb00863.x)). In software the results are mixed. Four experiments
with 86 participants found that UML models from requirements analysis changed neither comprehension nor
modifiability of source code ([Scanniello et al., 2014](https://doi.org/10.1145/2491912)). An experiment with 24
participants found more correct answers to security questions when a data flow diagram linked to the code was
provided ([Schneider et al., 2024](https://arxiv.org/abs/2401.04446)). A diagram matched to the reader's task is
the better bet.

## Choose the type

| You need to show | Use | Mermaid keyword |
| --- | --- | --- |
| Parts of a system and what talks to what | Flowchart with subgraphs | `flowchart` |
| Where data comes from, changes and rests | Flowchart with labelled arrows | `flowchart` |
| What must exist or finish before what | Flowchart, one arrow meaning | `flowchart` |
| The allowed life of one thing | State diagram | `stateDiagram-v2` |
| Who calls whom, in what order | Sequence diagram | `sequenceDiagram` |
| Work that continues after the reply | Sequence diagram with open arrows | `sequenceDiagram` |
| What happens when a step fails | Sequence with `alt`, or flowchart with failure branches | either |
| Records and their relations | Entity relationship diagram | `erDiagram` |

Mermaid also has an `architecture` type (`architecture-beta` before version 13). It suits cloud layouts with icons.
A flowchart renders in more places and lets you label the arrows more freely.

## Examples

### Architecture

Question: which parts does an online booking touch, and which are outside our control?

```mermaid
flowchart LR
    member([Member]) --> web[Booking site]
    subgraph ours [Our systems]
        web --> api[Booking service]
        api --> db[(Bookings)]
        api --> outbox[(Outbox)]
        outbox --> mailer[Message sender]
    end
    mailer --> provider[Email provider]
```

Keep one level of detail. A diagram that mixes services with functions answers neither question.

### Data flow

Question: where does a member's address go?

```mermaid
flowchart LR
    form[Sign-up form] -->|name, address| service[Member service]
    service -->|full record| store[(Member database)]
    store -->|postcode only| export[Nightly export]
    export -->|counts per postcode| report[Usage report]
```

Label the arrows with the data, not the verb. The label is the reason the diagram exists.

### Dependencies

Question: what can be built in parallel, and what blocks release?

```mermaid
flowchart LR
    column[Add deadline column] --> set[Set deadline on new holds]
    set --> notice[Show deadline in notice]
    set --> expiry[Expire overdue holds]
    notice --> enable[Enable expiry]
    expiry --> enable
```

State what the arrow means, because "depends on" and "comes before" point in opposite directions. Here an arrow means
"must finish before". Check for cycles.

### State

Question: from which states may a hold be cancelled?

```mermaid
stateDiagram-v2
    [*] --> Waiting
    Waiting --> Ready: copy assigned
    Waiting --> Cancelled: member cancels
    Ready --> Collected: checked out
    Ready --> Expired: deadline passed
    Ready --> Cancelled: member cancels
    Collected --> [*]
    Expired --> [*]
    Cancelled --> [*]
```

The missing arrows matter as much as the drawn ones. Read out each pair of states without an arrow and confirm
that it is forbidden.

### Sequence

Question: what does the desk see when it checks out a held copy?

```mermaid
sequenceDiagram
    actor Staff
    participant Desk as Desk app
    participant Holds as Holds service
    Staff->>Desk: Scan copy and member card
    Desk->>Holds: Collect hold
    Holds-->>Desk: Collected, due date
    Desk-->>Staff: Show due date
```

Solid arrows are requests and dotted arrows are replies. Leave out participants that only pass messages through.

### Asynchronous work

Question: what is already guaranteed when the shopper sees "order placed"?

```mermaid
sequenceDiagram
    actor Shopper
    participant Shop
    participant Queue
    participant Worker
    participant Email as Email provider
    Shopper->>Shop: Place order
    Shop->>Shop: Save order and message together
    Shop-->>Shopper: Order placed
    Shop-)Queue: Order saved
    Queue-)Worker: Deliver, possibly twice
    Worker->>Email: Send receipt with order number as key
    Email-->>Worker: Accepted
    Note over Queue,Worker: A repeated delivery must not send a second receipt
```

The open arrow `-)` means the sender does not wait. Show the point where the caller gets an answer, and say what
happens on repeated delivery.

### Failure paths

Question: what does the shopper see for each payment outcome?

```mermaid
sequenceDiagram
    actor Shopper
    participant Shop
    participant Pay as Payment provider
    Shopper->>Shop: Pay
    Shop->>Pay: Charge with order number as key
    alt approved
        Pay-->>Shop: Approved
        Shop-->>Shopper: Order confirmed
    else declined
        Pay-->>Shop: Declined
        Shop-->>Shopper: Choose another method
    else no answer in 10 seconds
        Shop-->>Shopper: Payment being checked
        Shop->>Pay: Look up charge by order number
    end
```

The third branch is the one usually missing. No answer is not the same as a refusal, and charging again without a
key could take the money twice.

When the outcome depends on conditions more than on participants, use a flowchart:

```mermaid
flowchart TD
    start[Receive file] --> valid{Readable?}
    valid -->|no| reject[Reject and tell the sender]
    valid -->|yes| load[Load rows]
    load --> ok{All rows loaded?}
    ok -->|yes| done[Mark complete]
    ok -->|no, attempts left| load
    ok -->|no, attempts used| hold[Set aside and alert]
```

Give every retry a limit and every failure an owner.

### Records

Question: can one hold be linked to more than one copy?

```mermaid
erDiagram
    MEMBER ||--o{ HOLD : places
    TITLE ||--o{ HOLD : "is requested by"
    TITLE ||--|{ COPY : has
    COPY |o--o| HOLD : "is assigned to"
```

Read each line in both directions. `||` is exactly one, `|o` or `o|` zero or one, `o{` zero or more, and `|{` one or more.

## Syntax traps

- Lowercase `end` closes a block. As a flowchart node or in sequence text it can break the diagram; write `End` or put it
  in quotes or brackets.
- Put a label in double quotes if it contains brackets, quotes or other punctuation: `a["Retry (3 times)"]`.
- In `A---oB` the `o` is read as a circle ending, and `x` as a cross. Add a space: `A --- oB`.
- In a sequence message a semicolon ends the statement. Write `#59;` or rephrase.
- In a state diagram, give a state an id without spaces and describe it: `state "Ready for pickup" as Ready`.
- Transitions cannot join inner states of two different composite states.

## Check before committing

1. It renders where readers will see it.
2. It answers its question without the surrounding text.
3. Names match the specs and code exactly.
4. It has roughly 12 nodes or fewer (a rule of thumb). Split it by question if not.
5. Meaning does not depend on colour alone, and the text states the conclusion for people who cannot see it.
6. It agrees with the scenarios: each failure branch has one, or a stated reason not to.

## Syntax sources

[Flowchart](https://mermaid.js.org/syntax/flowchart.html),
[sequence](https://mermaid.js.org/syntax/sequenceDiagram.html),
[state](https://mermaid.js.org/syntax/stateDiagram.html),
[entity relationship](https://mermaid.js.org/syntax/entityRelationshipDiagram.html),
[architecture](https://mermaid.js.org/syntax/architecture.html).
