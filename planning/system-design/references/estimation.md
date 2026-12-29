# Estimation

An estimate should be good enough to reject a design or to show that a worry is unfounded. Keep one or two
significant figures. More digits suggest a precision you do not have.

## Contents

- Peak rate
- Work in progress
- Storage
- Availability
- Fan-out
- Sensitivity

## Peak rate

    average per second = events per day / 86,400
    peak per second    = events in the busiest hour / 3,600 × burst factor

Use your own traffic to find the share in the busiest hour. If there is none, assume a figure, mark it, and test
the design at several times that. Averages mislead most when use follows office hours, a deadline or a sale.

Example: 120,000 searches a day averages 1.4 a second. With 20% in one hour and bursts at 5 times, the
peak is about 33 a second.

## Work in progress

Little's law: average items in the system = average arrival rate × average time each spends there.

    33 requests a second × 0.2 seconds ≈ 7 requests in progress
    33 requests a second × 4 seconds   ≈ 130 requests in progress

This is how a slow dependency exhausts a pool of connections although traffic has not changed. The law concerns
long-run averages, or a period that starts and ends empty, so it says nothing about a momentary spike. See John
Little's
[review of the law on its 50th anniversary](https://people.cs.umass.edu/~emery/classes/cmpsci691st/readings/OS/Littles-Law-50-Years-Later.pdf).

## Storage

    rows per year × bytes per row × copies × (1 + index overhead)

Measure bytes per row and index overhead from a sample. Include backups, logs and history, which can outgrow the
main data.

## Availability

Permitted downtime = period × (1 − target).

| Target | In 30 days |
|---|---|
| 99% | 7.2 hours |
| 99.9% | 43 minutes |
| 99.95% | 22 minutes |
| 99.99% | 4.3 minutes |

If a request needs every one of several components, and they fail independently, multiply:

    0.999 × 0.999 × 0.9995 ≈ 0.9975, or about 108 minutes in 30 days

Real components often share a cause of failure, such as a network, a deployment or a credential. This cuts both
ways: redundant copies help less than the arithmetic promises, and a chain may do slightly better than the
product.

A higher target is a purchase. Google's [chapter on risk](https://sre.google/sre-book/embracing-risk/) compares
the value of the additional availability with its cost: raising 99.9% to 99.99% on a service that earns $1
million is worth about $900.

## Fan-out

If one request waits for many parallel calls, rare slowness becomes common:

    chance that at least one is slow = 1 − (1 − p)^n
    p = 1%, n = 100: 1 − 0.99^100 ≈ 63%

Jeffrey Dean and Luiz André Barroso use this case in
[The tail at scale](https://www.barroso.org/publications/TheTailAtScale.pdf). It assumes the slow calls are
independent.

## Sensitivity

List the assumed inputs. Multiply and divide each by ten, and see whether the choice of design changes.

| Input | Assumed | If 10 times higher | Changes the design? |
|---|---|---|---|
| Searches per booking | 10 | 330 a second at peak | No, but load test it |
| Record size | 1 KB | 44 GB a year | No |
| Clinics | 300 | 330 searches a second, more support work | Perhaps the operations, not the shape |

Spend checking time only on inputs that change the design. If none do, the estimate is finished.
