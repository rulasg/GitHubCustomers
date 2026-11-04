# How to Add a Collaborator

```ps
# Get the current collaborators for the repository
$c = Get-GcRepoCollaborators other

# Get the collaborator to add
$a = HubbersHelper\Search-HubberV2 ahmadzreik -PassThru

# Add $a to $c
$a | Add-GcRepoCollaborator -Collaborators $c -Team github -Timezone CET

# Save $C to the repo
$pr = Set-GcRepoCollaborators -Repo other -Collaborators $c

# Open the $pr to merge
open $pr

```