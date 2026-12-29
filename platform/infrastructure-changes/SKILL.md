---
name: infrastructure-changes
description: "Make infrastructure, deployment and configuration changes that are reviewed as a concrete plan, released gradually and easy to reverse: OpenTofu or Terraform, Kubernetes manifests and Helm or Kustomize overlays, GitOps repositories, CI workflows, and encrypted secrets. Use when editing or reviewing any of these, when a plan shows a replacement or destroy, when renaming or moving managed resources, or when preparing a production rollout and its rollback."
---

# Infrastructure changes

A one-line infrastructure edit can delete a database. Review what the change **will do** as well as what the text says: the plan, the rendered manifests, or the difference against the live system.

Commands were checked with OpenTofu 1.13 and kubectl 1.33. OpenTofu's commands follow Terraform's, so `terraform` can usually replace `tofu`. Check its own documentation for `removed` blocks and newer options.

**Not for:** finding out why production is unhealthy (see `incident-triage`), or application code with no effect on deployment.

## Ground rules

- **Prepare and apply are separate steps.** You can edit, validate and plan freely. Applying, rolling back, scaling, restarting or deleting needs explicit approval from the person responsible for that environment, for that action. Approval for staging does not cover production.
- **Use the normal path.** If a pipeline applies on merge, let it. A local apply uses your credentials and versions, and nobody else sees it.
- **No manual fixes that are not written back.** The next automated run reverts them, or they are lost.

## Inputs

- The goal and the environments involved.
- Where the source of truth lives, and what applies it: a pipeline, a controller in the cluster, or a person.
- What depends on the resource, and whether it holds data.
- Maintenance windows, and who needs to know.

## 1. Understand before editing

Find out which file actually produces the running configuration. A shared base affects every environment, and an overlay affects one. Do not edit rendered output or values that automation writes, such as image tags.

Check whether the live system already differs from the code. If it does, resolve that in its own change. Otherwise your plan will mix your edit with someone else's, and reviewers will not be able to tell them apart.

## 2. Classify the risk

| Question | If yes |
|---|---|
| Does it hold data (database, volume, bucket, queue)? | Any replace or destroy stops the review until backup and restore are confirmed |
| Does it control access (identity, network, certificates, DNS)? | Work out how you get back in if it goes wrong, and use a separate session to test |
| Is it shared by several services? | Change one consumer first, and tell the others |
| Is the reversal slower than the change (DNS caches, data moves, storage growth)? | Split it into smaller steps |

## 3. Plan and read the plan

### OpenTofu or Terraform

```bash
tofu fmt -check -recursive
tofu validate
tofu plan -input=false -out=change.tfplan
tofu show change.tfplan
tofu show -json change.tfplan \
  | jq -r '.resource_changes[] | select(.change.actions | index("delete"))
           | "\(.change.actions | join("+")) \(.address)"'      # every destroy or replace
```

- Read every `-/+` or `+/-` (replace) and `-` (destroy) line and explain each one in the review. The summary counts a replacement as one add and one destroy.
- For a replacement, find the attribute that forces it. Often it is a name or location that did not need to change.
- [Apply the saved plan](https://opentofu.org/docs/cli/commands/apply/), so that what runs is what was reviewed. Treat the plan file and the JSON output as sensitive, because [both can contain secrets in plain text](https://opentofu.org/docs/cli/commands/show/), and do not commit them.
- With [`-detailed-exitcode`](https://opentofu.org/docs/cli/commands/plan/), 0 means no changes, 1 an error and 2 changes. This is useful for detecting drift on a schedule.
- `-target` is meant for exceptional recovery. Used routinely, it hides pending changes.
- Commit the [dependency lock file](https://opentofu.org/docs/language/files/dependency-lock/), so that everyone uses the same provider versions.
- State [can contain passwords in plain text](https://opentofu.org/docs/language/state/sensitive-data/). Keep it in a remote backend with encryption, restricted access and locking.

### Kubernetes

```bash
render=$(mktemp -d)                                         # private: the output can contain Secrets
kubectl kustomize overlays/staging > "$render/staging.yaml" # render locally, then compare with the old render
kubectl config current-context                              # confirm the cluster before the next command
kubectl diff -k overlays/staging                            # exit 0 none, 1 differences, above 1 an error
```

`kubectl diff` [compares with the live cluster](https://kubernetes.io/docs/reference/kubectl/generated/kubectl_diff/), so it needs credentials for it. Without them, compare the rendered output of the old and new versions. Delete the rendered files afterwards (`rm -r -- "$render"`).

Check in the rendered output:

- **Probes.** Readiness decides whether a pod receives traffic, and liveness restarts it. A liveness check that depends on a database [can restart every pod at once](https://kubernetes.io/docs/concepts/workloads/pods/probes/) when that database is slow.
- **Requests and limits**, and room in the cluster for the extra pods created during a rollout.
- **Selectors and names.** A changed name creates a new object. In a GitOps controller with pruning, removing or renaming a file [deletes the old object](https://fluxcd.io/flux/components/kustomize/kustomizations/).
- **Configuration reload.** Changing a ConfigMap does not restart pods that read it as environment variables. Generated names with a content hash solve this.

### CI workflows

- Lint workflows and their scripts, for example with [`actionlint`](https://github.com/rhysd/actionlint) and `shellcheck`.
- [Pin third-party actions to a full commit SHA](https://docs.github.com/en/actions/reference/security/secure-use), and give the job token only the permissions it needs.
- Do not run code from an untrusted pull request in a job that has secrets.

## 4. Handle secrets

- Never put a secret in code, a variable default, a plan output, a pipeline log or a review comment. A Kubernetes `Secret` manifest is [encoded, not encrypted](https://kubernetes.io/docs/concepts/configuration/secret/).
- Edit encrypted files with their own tool, so that plain text is not left on disk. Use different keys for each environment.
- If a secret was committed, replace it first and clean up afterwards. Deleting the commit does not make it secret again.
- Rotate in two steps: accept the old and the new, move the users over, then remove the old.

## 5. Release gradually

Configuration deserves the same care as code. The SRE Workbook asks for [gradual deployment, the ability to roll back, and automatic rollback](https://sre.google/workbook/configuration-design/) if the change could cut off the operator.

1. Apply in the least important environment that resembles production.
2. In production, start with one instance, zone or small share of traffic. Compare it with an unchanged group at the same time, because [comparing with an earlier hour](https://sre.google/workbook/canarying-releases/) mixes in ordinary changes in traffic.
3. Decide the stop condition in advance: which measure, which threshold, how long.
4. Leave enough time between steps for slow effects, such as memory growth or a daily job.

If a canary fails, find out why. Loosening its threshold to get a release through removes the protection for every later release.

## 6. Plan the way back

| Change | Way back | Limits |
|---|---|---|
| Deployment image or settings | Revert the commit. In an emergency, `kubectl rollout undo`, then revert the commit too | A controller will reapply the commit if you do not revert it |
| OpenTofu attribute | Revert and apply a new plan | A replaced resource does not get its data back |
| Resource removed from code | None for the object itself | Restore from backup |
| DNS | Restore the record | Cached answers live until their lifetime ends, so lower it a day before |

Set [`prevent_destroy`](https://opentofu.org/docs/language/resources/behavior/) on resources that hold data, and turn on the provider's own deletion protection too. `prevent_destroy` stops working when the whole resource block is deleted, because the setting is deleted with it.

## Worked example: rename a bucket resource

A reviewer wants `terraform_data.bucket` to be called `covers`. In this small example, `terraform_data` stands in for the bucket that holds a library's cover images.

**Poor.** Change the label and look only at the small text difference. The plan says otherwise:

```text
  # terraform_data.bucket will be destroyed
  # (because terraform_data.bucket is not in configuration)
  # terraform_data.covers will be created
Plan: 1 to add, 0 to change, 1 to destroy.
```

**Better.** Record the move in the same change:

```hcl
moved {
  from = terraform_data.bucket
  to   = terraform_data.covers
}
```

```text
  # terraform_data.bucket has moved to terraform_data.covers
Plan: 0 to add, 0 to change, 0 to destroy.
```

To stop managing a resource without deleting it, use a `removed` block with `destroy = false` in its `lifecycle`. The plan then reports `1 to forget`. Both outputs come from running these examples.

## Output

Put this in the review request:

```text
Change:      rename bucket resource, no real change to infrastructure
Affects:     production catalogue storage (holds data)
Plan:        0 add, 0 change, 0 destroy. Saved plan from commit 4f1c2ab
Destroys:    none
Rollout:     staging, then production after approval by the storage owner
Watch:       image errors on the catalogue page, 30 minutes
Way back:    revert the commit, and add the reverse moved block
Not checked: provider behaviour in the second region
```

## Check the result

After the approved apply, a new plan should show no changes. Confirm that the running version is the intended one (`kubectl rollout status`), then check the user-facing measure and not only that pods are ready.

## Common failures

- Approving a plan that was made before the last merge. Plan again after rebasing.
- Upgrading a provider in the same change as a resource edit, so that nobody can tell which one caused the plan.
- Adding instances when the limit is the number of database connections.
- Ignoring a "known after apply" value on an attribute that forces replacement.
