
Set-MyInvokeCommandAlias -Alias UpdateProject -Command 'ProjectHelper\Update-Project -owner {owner} -projectNumber {projectnumber}'
Set-MyInvokeCommandAlias -Alias UpdateProjectAsync -Command 'Import-Module {projecthelper} ; ProjectHelper\Update-Project -owner {owner} -projectNumber {projectnumber}'

class ValidProjectNames : System.Management.Automation.IValidateSetValuesGenerator { [String[]] GetValidValues() { return GetValidProjectNames}}
class ValidRepoNames : System.Management.Automation.IValidateSetValuesGenerator { [String[]] GetValidValues() { return GetValidRepoNames}}

function Update-GcProject{
    [CmdletBinding()]
    [Alias("ucp")]
    param(
        [Parameter()][switch]$IncludeDone,
        [Parameter()][switch]$Force,
        
        [Parameter()][ValidateSet([ValidProjectNames])][Alias("P")][string]$ProjectName
    )

    ">>>" | Write-MyDebug -Section "Update-GcProject"

    $gcp = getGcProject

    # Sync single project if specified
    $plist = $gcp.$ProjectName ?? $gcp.Values

    $calls = @()

    foreach($project in $plist){

        #TODO: Remove hadcoded path to ProjectHelper module and use a dynamic path instead
        $params = @{
            projecthelper = "/Users/rulasg/code/ProjectHelper"
            owner=$project.Owner
            projectnumber=$project.ProjectNumber
        }

        # $result = Invoke-MyCommand -Command UpdateProject -Parameters $params
        $call = Invoke-MyCommandAsync -Command UpdateProjectAsync -Parameters $params

        $calls += $call

        if(-not $call){
            "Failed calling to update project [$($project.ProjectName)]." | Write-MyError
        }
    }

    # Wait for all the jobs to finish
    $calls | Wait-MyCommandAsync 

    # Process each call
    foreach($call in $calls){
        "Update Project [$($call.Parameters.projectnumber)] ..." | Write-MyHost
        
        $res = $call | Receive-MyCommandAsync

        # Check for false if update failed
        if(-not $res){
            "Failed calling to update project [$($call.Parameters.projectnumber)]." | Write-MyError
        } else {
            $res
        }
    }

} Export-ModuleMember -Function Update-GcProject -Alias ucp

function Get-GcProjectItems{
    [CmdletBinding()]
    param(
        [Parameter(Position = 0)] [string[]]$Filter,
        [Parameter(Position = 1)][string[]]$Attributes,
        [Parameter()][switch]$IncludeDone,
        [Parameter()][switch]$Force,
        [Parameter()][switch]$PassThru,
        # [Parameter()][string]$FieldName,
        # [Parameter()][switch]$AnyField,
        # [Parameter()][switch]$Exact
        
        [Parameter()][string]$ProjectNumber,
        
        [Parameter()][ValidateSet([ValidRepoNames])][Alias("R")][string]$RepositoryName,
        [Parameter()][ValidateSet([ValidProjectNames])][Alias("P")][string]$ProjectName
    )

    $found = @((Get-AllItems -Force:$Force -ProjectName:$ProjectName).Values)


    # Owner and ProjectNumber filtering
    if(-Not [string]::IsNullOrEmpty($ProjectNumber)){
        $found = @($found | Where-Object {$_.projectNumber -eq $ProjectNumber})
    }

    # ProjectName 
    if(-Not [string]::IsNullOrEmpty($ProjectName)){
        $projectnumber = (getGcProject -ProjectName $ProjectName).Values.ProjectNumber
    }

    # ProjectNumber filtering    if(-Not [string]::IsNullOrEmpty($ProjectNumber)){
    if(-Not [string]::IsNullOrEmpty($ProjectNumber)){
        $found = @($found | Where-Object {$_.projectNumber -eq $ProjectNumber})
    }

    #IncludeDone
    if($IncludeDone){
        $found = @($found)
    } else {
        $found = @($found | Where-Object {$_.Status -ne "Done"})
    }

    #RepositoryName
    if(-Not [string]::IsNullOrEmpty($RepositoryName)){
        $found = @($found | Where-Object {$_.RepositoryName -eq $RepositoryName})
    }

    #Filter
    if(-Not [string]::IsNullOrEmpty($Filter)){
        $found = @($found | Where-Object {$_.Title -match $Filter})
    }


    if($PassThru){
        $ret = $found
    } else {
        $ret = $found | Format-ProjectItem -Attributes $Attributes
    }

    return $ret
} Export-ModuleMember -Function Get-GcProjectItems

function Search-GcProjectItems{
    [CmdletBinding()]
    [Alias ("scpi")]
    param(
        [Parameter(Position = 0)] [string[]]$Filter,
        [Parameter(Position = 1)][string[]]$Attributes,
        [Parameter()][switch]$IncludeDone,
        [Parameter()][switch]$Force,
        [Parameter()][switch]$PassThru,
        # [Parameter()][string]$FieldName,
        # [Parameter()][switch]$AnyField,
        # [Parameter()][switch]$Exact
        
        [Parameter()][string]$ProjectNumber,
        
        [Parameter()][ValidateSet([ValidRepoNames])][Alias("R")][string]$RepositoryName,
        [Parameter()][ValidateSet([ValidProjectNames])][Alias("P")][string]$ProjectName
    )

    $defaultAttributes = @("id","RepositoryName","Title","Url")
    $attr = $defaultAttributes + $Attributes | Select-Object -Unique

    $params = @{
        Filter = $Filter
        Attributes = $attr
        IncludeDone = $IncludeDone
        Force = $Force.IsPresent
        PassThru = $PassThru.IsPresent
        ProjectNumber = $ProjectNumber
        ProjectName = $ProjectName
    }

    if(-Not [string]::IsNullOrWhiteSpace($RepositoryName)){
        $params.RepositoryName = $RepositoryName
    }

    $list =  Get-GcProjectItems @params

    return $list
} Export-ModuleMember -Function Search-GcProjectItems -Alias scpi