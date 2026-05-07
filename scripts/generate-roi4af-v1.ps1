$ErrorActionPreference = 'Stop'

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$DefaultRoot = Join-Path $ProjectRoot 'force-app/main/default'
$MetadataNs = 'http://soap.sforce.com/2006/04/metadata'

function Write-Utf8NoBom {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Content
    )

    $directory = Split-Path -Parent $Path
    if ($directory) {
        New-Item -ItemType Directory -Force -Path $directory | Out-Null
    }

    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, ($Content.Trim() + [Environment]::NewLine), $utf8NoBom)
}

function Write-MetadataFile {
    param(
        [Parameter(Mandatory = $true)][string]$RelativePath,
        [Parameter(Mandatory = $true)][string]$Content
    )

    Write-Utf8NoBom -Path (Join-Path $DefaultRoot $RelativePath) -Content $Content
}

function Escape-Xml {
    param([string]$Value)

    if ($null -eq $Value) {
        return ''
    }

    return [System.Security.SecurityElement]::Escape($Value)
}

function Write-CustomObject {
    param(
        [Parameter(Mandatory = $true)][hashtable]$Object
    )

    $nameLabel = Escape-Xml $Object.NameLabel
    if ($Object.NameType -eq 'AutoNumber') {
        $displayFormat = Escape-Xml $Object.DisplayFormat
        $nameField = @"
        <displayFormat>$displayFormat</displayFormat>
        <label>$nameLabel</label>
        <type>AutoNumber</type>
"@
    }
    else {
        $nameField = @"
        <label>$nameLabel</label>
        <type>Text</type>
"@
    }

    $label = Escape-Xml $Object.Label
    $plural = Escape-Xml $Object.Plural
    $description = Escape-Xml $Object.Description
    $xml = @"
<?xml version="1.0" encoding="UTF-8"?>
<CustomObject xmlns="$MetadataNs">
    <deploymentStatus>Deployed</deploymentStatus>
    <description>$description</description>
    <enableActivities>true</enableActivities>
    <enableBulkApi>true</enableBulkApi>
    <enableFeeds>false</enableFeeds>
    <enableHistory>true</enableHistory>
    <enableReports>true</enableReports>
    <enableSearch>true</enableSearch>
    <enableSharing>true</enableSharing>
    <enableStreamingApi>true</enableStreamingApi>
    <label>$label</label>
    <nameField>
$nameField
    </nameField>
    <pluralLabel>$plural</pluralLabel>
    <sharingModel>ReadWrite</sharingModel>
</CustomObject>
"@

    Write-MetadataFile -RelativePath "objects/$($Object.Api)/$($Object.Api).object-meta.xml" -Content $xml
}

function Write-FieldFile {
    param(
        [Parameter(Mandatory = $true)][string]$ObjectApi,
        [Parameter(Mandatory = $true)][string]$FieldApi,
        [Parameter(Mandatory = $true)][string]$InnerXml
    )

    $xml = @"
<?xml version="1.0" encoding="UTF-8"?>
<CustomField xmlns="$MetadataNs">
    <fullName>$FieldApi</fullName>
$InnerXml
</CustomField>
"@

    Write-MetadataFile -RelativePath "objects/$ObjectApi/fields/$FieldApi.field-meta.xml" -Content $xml
}

function Get-PicklistValuesXml {
    param(
        [Parameter(Mandatory = $true)][object[]]$Values,
        [string]$DefaultValue
    )

    $parts = @()
    foreach ($value in $Values) {
        $isDefault = if ($value -eq $DefaultValue) { 'true' } else { 'false' }
        $escaped = Escape-Xml $value
        $parts += @"
            <value>
                <fullName>$escaped</fullName>
                <default>$isDefault</default>
                <label>$escaped</label>
            </value>
"@
    }
    return ($parts -join [Environment]::NewLine)
}

function Write-Field {
    param(
        [Parameter(Mandatory = $true)][hashtable]$Field
    )

    $label = Escape-Xml $Field.Label
    switch ($Field.Kind) {
        'Text' {
            $length = $Field.Length
            $inner = @"
    <externalId>false</externalId>
    <label>$label</label>
    <length>$length</length>
    <required>false</required>
    <trackHistory>false</trackHistory>
    <type>Text</type>
    <unique>false</unique>
"@
        }
        'LongTextArea' {
            $length = $Field.Length
            $lines = $Field.VisibleLines
            $inner = @"
    <label>$label</label>
    <length>$length</length>
    <trackHistory>false</trackHistory>
    <type>LongTextArea</type>
    <visibleLines>$lines</visibleLines>
"@
        }
        'Checkbox' {
            $defaultValue = if ($Field.DefaultValue) { 'true' } else { 'false' }
            $inner = @"
    <defaultValue>$defaultValue</defaultValue>
    <label>$label</label>
    <trackHistory>false</trackHistory>
    <type>Checkbox</type>
"@
        }
        'Picklist' {
            $valuesXml = Get-PicklistValuesXml -Values $Field.Values -DefaultValue $Field.DefaultValue
            $inner = @"
    <label>$label</label>
    <required>false</required>
    <trackHistory>false</trackHistory>
    <type>Picklist</type>
    <valueSet>
        <restricted>true</restricted>
        <valueSetDefinition>
            <sorted>false</sorted>
$valuesXml
        </valueSetDefinition>
    </valueSet>
"@
        }
        'Lookup' {
            $referenceTo = Escape-Xml $Field.ReferenceTo
            $relationshipLabel = Escape-Xml $Field.RelationshipLabel
            $relationshipName = Escape-Xml $Field.RelationshipName
            $inner = @"
    <deleteConstraint>SetNull</deleteConstraint>
    <label>$label</label>
    <referenceTo>$referenceTo</referenceTo>
    <relationshipLabel>$relationshipLabel</relationshipLabel>
    <relationshipName>$relationshipName</relationshipName>
    <required>false</required>
    <trackHistory>false</trackHistory>
    <type>Lookup</type>
"@
        }
        'Number' {
            $precision = $Field.Precision
            $scale = $Field.Scale
            $inner = @"
    <label>$label</label>
    <precision>$precision</precision>
    <required>false</required>
    <scale>$scale</scale>
    <trackHistory>false</trackHistory>
    <type>Number</type>
"@
        }
        'Currency' {
            $precision = $Field.Precision
            $scale = $Field.Scale
            $inner = @"
    <label>$label</label>
    <precision>$precision</precision>
    <required>false</required>
    <scale>$scale</scale>
    <trackHistory>false</trackHistory>
    <type>Currency</type>
"@
        }
        'Percent' {
            $precision = $Field.Precision
            $scale = $Field.Scale
            $inner = @"
    <label>$label</label>
    <precision>$precision</precision>
    <required>false</required>
    <scale>$scale</scale>
    <trackHistory>false</trackHistory>
    <type>Percent</type>
"@
        }
        'Date' {
            $inner = @"
    <label>$label</label>
    <required>false</required>
    <trackHistory>false</trackHistory>
    <type>Date</type>
"@
        }
        'DateTime' {
            $inner = @"
    <label>$label</label>
    <required>false</required>
    <trackHistory>false</trackHistory>
    <type>DateTime</type>
"@
        }
        default {
            throw "Unsupported field kind '$($Field.Kind)' for $($Field.Object).$($Field.Api)"
        }
    }

    Write-FieldFile -ObjectApi $Field.Object -FieldApi $Field.Api -InnerXml $inner
}

function Write-Layout {
    param(
        [Parameter(Mandatory = $true)][hashtable]$Object,
        [Parameter(Mandatory = $true)][hashtable[]]$ObjectFields
    )

    $layoutLabel = "$($Object.Label) Layout"
    $fileName = "$($Object.Api)-$layoutLabel.layout-meta.xml"
    $nameBehavior = if ($Object.NameType -eq 'AutoNumber') { 'Readonly' } else { 'Required' }
    $items = @(
        @{ Field = 'Name'; Behavior = $nameBehavior },
        @{ Field = 'OwnerId'; Behavior = 'Edit' }
    )

    foreach ($field in $ObjectFields) {
        $items += @{ Field = $field.Api; Behavior = 'Edit' }
    }

    if ($script:layoutFieldsByObject -and $script:layoutFieldsByObject.ContainsKey($Object.Api)) {
        $includedFields = @($script:layoutFieldsByObject[$Object.Api])
        $items = @($items | Where-Object { $includedFields -contains $_.Field })
    }

    $leftItems = @()
    $rightItems = @()
    for ($i = 0; $i -lt $items.Count; $i++) {
        if ($i % 2 -eq 0) {
            $leftItems += $items[$i]
        }
        else {
            $rightItems += $items[$i]
        }
    }

    function Get-LayoutItemsXml {
        param([object[]]$LayoutItems)

        $parts = @()
        foreach ($item in $LayoutItems) {
            $parts += @"
            <layoutItems>
                <behavior>$($item.Behavior)</behavior>
                <field>$($item.Field)</field>
            </layoutItems>
"@
        }
        return ($parts -join [Environment]::NewLine)
    }

    $leftXml = Get-LayoutItemsXml -LayoutItems $leftItems
    $rightXml = Get-LayoutItemsXml -LayoutItems $rightItems
    $label = Escape-Xml $Object.Label
    $xml = @"
<?xml version="1.0" encoding="UTF-8"?>
<Layout xmlns="$MetadataNs">
    <layoutSections>
        <customLabel>false</customLabel>
        <detailHeading>false</detailHeading>
        <editHeading>true</editHeading>
        <label>Information</label>
        <layoutColumns>
$leftXml
        </layoutColumns>
        <layoutColumns>
$rightXml
        </layoutColumns>
        <style>TwoColumnsTopToBottom</style>
    </layoutSections>
    <layoutSections>
        <customLabel>false</customLabel>
        <detailHeading>false</detailHeading>
        <editHeading>true</editHeading>
        <label>System Information</label>
        <layoutColumns>
            <layoutItems>
                <behavior>Readonly</behavior>
                <field>CreatedById</field>
            </layoutItems>
            <layoutItems>
                <behavior>Readonly</behavior>
                <field>LastModifiedById</field>
            </layoutItems>
        </layoutColumns>
        <layoutColumns>
        </layoutColumns>
        <style>TwoColumnsTopToBottom</style>
    </layoutSections>
    <showEmailCheckbox>false</showEmailCheckbox>
    <showHighlightsPanel>false</showHighlightsPanel>
    <showInteractionLogPanel>false</showInteractionLogPanel>
    <showRunAssignmentRulesCheckbox>false</showRunAssignmentRulesCheckbox>
    <showSubmitAndAttachButton>false</showSubmitAndAttachButton>
    <summaryLayout>
        <masterLabel>00h000000000000</masterLabel>
        <sizeX>4</sizeX>
        <sizeY>0</sizeY>
        <summaryLayoutStyle>Default</summaryLayoutStyle>
    </summaryLayout>
</Layout>
"@

    Write-MetadataFile -RelativePath "layouts/$fileName" -Content $xml
}

function New-TextField {
    param($Object, $Api, $Label, $Length = 80)
    return @{ Object = $Object; Api = $Api; Label = $Label; Kind = 'Text'; Length = $Length }
}

function New-LongTextField {
    param($Object, $Api, $Label, $Length = 32768, $VisibleLines = 4)
    return @{ Object = $Object; Api = $Api; Label = $Label; Kind = 'LongTextArea'; Length = $Length; VisibleLines = $VisibleLines }
}

function New-CheckboxField {
    param($Object, $Api, $Label, [bool]$DefaultValue = $false)
    return @{ Object = $Object; Api = $Api; Label = $Label; Kind = 'Checkbox'; DefaultValue = $DefaultValue }
}

function New-PicklistField {
    param($Object, $Api, $Label, [object[]]$Values, $DefaultValue)
    return @{ Object = $Object; Api = $Api; Label = $Label; Kind = 'Picklist'; Values = $Values; DefaultValue = $DefaultValue }
}

function New-LookupField {
    param($Object, $Api, $Label, $ReferenceTo, $RelationshipLabel, $RelationshipName)
    return @{
        Object = $Object
        Api = $Api
        Label = $Label
        Kind = 'Lookup'
        ReferenceTo = $ReferenceTo
        RelationshipLabel = $RelationshipLabel
        RelationshipName = $RelationshipName
    }
}

function New-NumberField {
    param($Object, $Api, $Label, $Precision = 18, $Scale = 0)
    return @{ Object = $Object; Api = $Api; Label = $Label; Kind = 'Number'; Precision = $Precision; Scale = $Scale }
}

function New-CurrencyField {
    param($Object, $Api, $Label, $Precision = 18, $Scale = 2)
    return @{ Object = $Object; Api = $Api; Label = $Label; Kind = 'Currency'; Precision = $Precision; Scale = $Scale }
}

function New-PercentField {
    param($Object, $Api, $Label, $Precision = 18, $Scale = 2)
    return @{ Object = $Object; Api = $Api; Label = $Label; Kind = 'Percent'; Precision = $Precision; Scale = $Scale }
}

function New-DateField {
    param($Object, $Api, $Label)
    return @{ Object = $Object; Api = $Api; Label = $Label; Kind = 'Date' }
}

function New-DateTimeField {
    param($Object, $Api, $Label)
    return @{ Object = $Object; Api = $Api; Label = $Label; Kind = 'DateTime' }
}

$objects = @(
    @{
        Api = 'Agent_ROI_Template__c'
        Label = 'Agent ROI Template'
        Plural = 'Agent ROI Templates'
        NameLabel = 'ROI Template Name'
        NameType = 'Text'
        Description = 'Defines reusable ROI formula logic and validation state for Agentforce agents.'
    },
    @{
        Api = 'Agent_Template__c'
        Label = 'Agent Template'
        Plural = 'Agent Templates'
        NameLabel = 'Template Name'
        NameType = 'Text'
        Description = 'Stores reusable business-facing Sales, Service, and Operations agent templates.'
    },
    @{
        Api = 'Agent_Registry__c'
        Label = 'Agent Registry'
        Plural = 'Agent Registries'
        NameLabel = 'Agent Name'
        NameType = 'Text'
        Description = 'Stores one logical Salesforce Agentforce agent and its governance lifecycle.'
    },
    @{
        Api = 'Agent_Task_Template__c'
        Label = 'Agent Task Template'
        Plural = 'Agent Task Templates'
        NameLabel = 'Task Name'
        NameType = 'Text'
        Description = 'Stores predefined and requested tasks or actions available from an agent template.'
    },
    @{
        Api = 'Agent_Action_Policy__c'
        Label = 'Agent Action Policy'
        Plural = 'Agent Action Policies'
        NameLabel = 'Policy Name'
        NameType = 'Text'
        Description = 'Stores runtime control policies such as allow, block, require approval, or log only.'
    },
    @{
        Api = 'Agent_Run__c'
        Label = 'Agent Run'
        Plural = 'Agent Runs'
        NameLabel = 'Run Number'
        NameType = 'AutoNumber'
        DisplayFormat = 'RUN-{000000}'
        Description = 'Stores every agent execution, cycle, or session for metrics, audit, and ROI.'
    },
    @{
        Api = 'Agent_Run_Metric__c'
        Label = 'Agent Run Metric'
        Plural = 'Agent Run Metrics'
        NameLabel = 'Metric Name'
        NameType = 'Text'
        Description = 'Stores metric name and value pairs linked to an agent run.'
    },
    @{
        Api = 'Agent_ROI_Variable__c'
        Label = 'Agent ROI Variable'
        Plural = 'Agent ROI Variables'
        NameLabel = 'Variable Label'
        NameType = 'Text'
        Description = 'Defines the approved variables that an ROI formula may reference.'
    },
    @{
        Api = 'Agent_ROI_Result__c'
        Label = 'Agent ROI Result'
        Plural = 'Agent ROI Results'
        NameLabel = 'ROI Result Name'
        NameType = 'Text'
        Description = 'Stores calculated ROI snapshots for an agent and reporting period.'
    },
    @{
        Api = 'Agent_Deployment_Request__c'
        Label = 'Agent Deployment Request'
        Plural = 'Agent Deployment Requests'
        NameLabel = 'Request Number'
        NameType = 'AutoNumber'
        DisplayFormat = 'REQ-{000000}'
        Description = 'Stores a business request, approval status, and deployment state for an agent.'
    },
    @{
        Api = 'Agent_Deployment_Log__c'
        Label = 'Agent Deployment Log'
        Plural = 'Agent Deployment Logs'
        NameLabel = 'Log Name'
        NameType = 'Text'
        Description = 'Stores deployment runner, validation, activation, and failure log messages.'
    },
    @{
        Api = 'Agent_Action_Log__c'
        Label = 'Agent Action Log'
        Plural = 'Agent Action Logs'
        NameLabel = 'Action Log Name'
        NameType = 'Text'
        Description = 'Stores control-layer audit events for agent actions and policy decisions.'
    }
)

$fields = @()
$fields += New-PicklistField 'Agent_ROI_Template__c' 'Template_Type__c' 'Template Type' @('Sales', 'Service', 'Operations', 'Other') 'Sales'
$fields += New-LongTextField 'Agent_ROI_Template__c' 'Formula_Text__c' 'Formula Text' 32768 5
$fields += New-LongTextField 'Agent_ROI_Template__c' 'Description__c' 'Description' 32768 4
$fields += New-CheckboxField 'Agent_ROI_Template__c' 'Is_Default__c' 'Is Default' $false
$fields += New-CheckboxField 'Agent_ROI_Template__c' 'Is_Active__c' 'Is Active' $true
$fields += New-DateTimeField 'Agent_ROI_Template__c' 'Last_Validated_At__c' 'Last Validated At'
$fields += New-PicklistField 'Agent_ROI_Template__c' 'Validation_Status__c' 'Validation Status' @('Not Validated', 'Valid', 'Invalid') 'Not Validated'
$fields += New-LongTextField 'Agent_ROI_Template__c' 'Validation_Message__c' 'Validation Message' 32768 4

$fields += New-PicklistField 'Agent_Template__c' 'Template_Type__c' 'Template Type' @('Sales', 'Service', 'Operations', 'Other') 'Sales'
$fields += New-LongTextField 'Agent_Template__c' 'Description__c' 'Description' 32768 4
$fields += New-CheckboxField 'Agent_Template__c' 'Is_Active__c' 'Is Active' $true
$fields += New-LookupField 'Agent_Template__c' 'Default_ROI_Template__c' 'Default ROI Template' 'Agent_ROI_Template__c' 'Agent Templates' 'Agent_Templates'

$fields += New-TextField 'Agent_Registry__c' 'Agent_API_Name__c' 'Agent API Name' 120
$fields += New-TextField 'Agent_Registry__c' 'Agentforce_Agent_Id__c' 'Agentforce Agent Id' 120
$fields += New-PicklistField 'Agent_Registry__c' 'Agent_Type__c' 'Agent Type' @('Sales', 'Service', 'Operations', 'Other') 'Sales'
$fields += New-PicklistField 'Agent_Registry__c' 'Status__c' 'Status' @('Draft', 'Submitted', 'Pending Approval', 'Approved', 'Rejected', 'Deploying', 'Live', 'Deployment Failed', 'Retired') 'Draft'
$fields += New-LookupField 'Agent_Registry__c' 'Business_Owner__c' 'Business Owner' 'User' 'Business Owned Agents' 'Business_Owned_Agents'
$fields += New-LookupField 'Agent_Registry__c' 'AgentForce_Admin__c' 'AgentForce Admin' 'User' 'AgentForce Admin Agents' 'AgentForce_Admin_Agents'
$fields += New-LookupField 'Agent_Registry__c' 'ROI_Template__c' 'ROI Template' 'Agent_ROI_Template__c' 'Agent Registries' 'Agent_Registries'
$fields += New-TextField 'Agent_Registry__c' 'Current_Version__c' 'Current Version' 40
$fields += New-DateTimeField 'Agent_Registry__c' 'Last_Deployed_At__c' 'Last Deployed At'

$fields += New-LookupField 'Agent_Task_Template__c' 'Agent_Template__c' 'Agent Template' 'Agent_Template__c' 'Agent Task Templates' 'Agent_Task_Templates'
$fields += New-PicklistField 'Agent_Task_Template__c' 'Action_Type__c' 'Action Type' @('Block', 'Approval', 'Enrich', 'Middleware', 'Route', 'Escalate', 'Other') 'Enrich'
$fields += New-LongTextField 'Agent_Task_Template__c' 'Description__c' 'Description' 32768 4
$fields += New-CheckboxField 'Agent_Task_Template__c' 'Is_Predefined__c' 'Is Predefined' $true
$fields += New-CheckboxField 'Agent_Task_Template__c' 'Requires_Admin_Review__c' 'Requires Admin Review' $false

$fields += New-LookupField 'Agent_Action_Policy__c' 'Agent__c' 'Agent' 'Agent_Registry__c' 'Action Policies' 'Action_Policies'
$fields += New-TextField 'Agent_Action_Policy__c' 'Action_Name__c' 'Action Name' 120
$fields += New-PicklistField 'Agent_Action_Policy__c' 'Policy_Type__c' 'Policy Type' @('Allow', 'Block', 'Require Approval', 'Log Only') 'Allow'
$fields += New-CheckboxField 'Agent_Action_Policy__c' 'Is_Active__c' 'Is Active' $true
$fields += New-LongTextField 'Agent_Action_Policy__c' 'Reason__c' 'Reason' 32768 4

$fields += New-LookupField 'Agent_Run__c' 'Agent__c' 'Agent' 'Agent_Registry__c' 'Agent Runs' 'Agent_Runs'
$fields += New-DateTimeField 'Agent_Run__c' 'Run_Start__c' 'Run Start'
$fields += New-DateTimeField 'Agent_Run__c' 'Run_End__c' 'Run End'
$fields += New-NumberField 'Agent_Run__c' 'Duration_MS__c' 'Duration MS' 18 0
$fields += New-PicklistField 'Agent_Run__c' 'Status__c' 'Status' @('Success', 'Failed', 'Escalated', 'Blocked', 'Partial') 'Success'
$fields += New-PicklistField 'Agent_Run__c' 'Channel__c' 'Channel' @('Salesforce', 'Agent API', 'Chat', 'Other') 'Salesforce'
$fields += New-LookupField 'Agent_Run__c' 'User__c' 'User' 'User' 'Agent Runs' 'User_Agent_Runs'
$fields += New-LongTextField 'Agent_Run__c' 'Input_Summary__c' 'Input Summary' 32768 4
$fields += New-LongTextField 'Agent_Run__c' 'Output_Summary__c' 'Output Summary' 32768 4
$fields += New-LongTextField 'Agent_Run__c' 'Error_Message__c' 'Error Message' 32768 4
$fields += New-CheckboxField 'Agent_Run__c' 'Escalated__c' 'Escalated' $false
$fields += New-CurrencyField 'Agent_Run__c' 'Cost__c' 'Cost' 18 2
$fields += New-CurrencyField 'Agent_Run__c' 'Revenue_Influenced__c' 'Revenue Influenced' 18 2
$fields += New-CurrencyField 'Agent_Run__c' 'Cost_Saved__c' 'Cost Saved' 18 2

$fields += New-LookupField 'Agent_Run_Metric__c' 'Agent_Run__c' 'Agent Run' 'Agent_Run__c' 'Agent Run Metrics' 'Agent_Run_Metrics'
$fields += New-TextField 'Agent_Run_Metric__c' 'Metric_Name__c' 'Metric Name' 120
$fields += New-NumberField 'Agent_Run_Metric__c' 'Metric_Value__c' 'Metric Value' 18 4
$fields += New-PicklistField 'Agent_Run_Metric__c' 'Metric_Unit__c' 'Metric Unit' @('Count', 'Currency', 'Seconds', 'Minutes', 'Percent', 'Other') 'Count'

$fields += New-LookupField 'Agent_ROI_Variable__c' 'Agent_ROI_Template__c' 'Agent ROI Template' 'Agent_ROI_Template__c' 'Agent ROI Variables' 'Agent_ROI_Variables'
$fields += New-TextField 'Agent_ROI_Variable__c' 'Variable_Name__c' 'Variable Name' 120
$fields += New-TextField 'Agent_ROI_Variable__c' 'Source_Object__c' 'Source Object' 120
$fields += New-TextField 'Agent_ROI_Variable__c' 'Source_Field__c' 'Source Field' 120
$fields += New-PicklistField 'Agent_ROI_Variable__c' 'Aggregation__c' 'Aggregation' @('Sum', 'Average', 'Count', 'Min', 'Max') 'Sum'
$fields += New-LongTextField 'Agent_ROI_Variable__c' 'Description__c' 'Description' 32768 4

$fields += New-LookupField 'Agent_ROI_Result__c' 'Agent__c' 'Agent' 'Agent_Registry__c' 'ROI Results' 'ROI_Results'
$fields += New-LookupField 'Agent_ROI_Result__c' 'ROI_Template__c' 'ROI Template' 'Agent_ROI_Template__c' 'ROI Results' 'ROI_Template_Results'
$fields += New-DateField 'Agent_ROI_Result__c' 'Period_Start__c' 'Period Start'
$fields += New-DateField 'Agent_ROI_Result__c' 'Period_End__c' 'Period End'
$fields += New-LongTextField 'Agent_ROI_Result__c' 'Formula_Text__c' 'Formula Text' 32768 5
$fields += New-PercentField 'Agent_ROI_Result__c' 'ROI_Value__c' 'ROI Value' 18 2
$fields += New-CurrencyField 'Agent_ROI_Result__c' 'Cost_Saved__c' 'Cost Saved' 18 2
$fields += New-CurrencyField 'Agent_ROI_Result__c' 'Revenue_Influenced__c' 'Revenue Influenced' 18 2
$fields += New-CurrencyField 'Agent_ROI_Result__c' 'Operating_Cost__c' 'Operating Cost' 18 2
$fields += New-DateTimeField 'Agent_ROI_Result__c' 'Calculated_At__c' 'Calculated At'
$fields += New-PicklistField 'Agent_ROI_Result__c' 'Calculation_Status__c' 'Calculation Status' @('Success', 'Failed') 'Success'
$fields += New-LongTextField 'Agent_ROI_Result__c' 'Calculation_Message__c' 'Calculation Message' 32768 4

$fields += New-TextField 'Agent_Deployment_Request__c' 'Use_Case_Name__c' 'Use Case Name' 120
$fields += New-PicklistField 'Agent_Deployment_Request__c' 'Category__c' 'Category' @('Sales', 'Service', 'Operations', 'Other') 'Sales'
$fields += New-LongTextField 'Agent_Deployment_Request__c' 'Use_Case_Description__c' 'Use Case Description' 32768 5
$fields += New-LongTextField 'Agent_Deployment_Request__c' 'Business_Problem__c' 'Business Problem' 32768 4
$fields += New-LongTextField 'Agent_Deployment_Request__c' 'Desired_Outcome__c' 'Desired Outcome' 32768 4
$fields += New-LongTextField 'Agent_Deployment_Request__c' 'Target_Users__c' 'Target Users' 32768 3
$fields += New-LongTextField 'Agent_Deployment_Request__c' 'Data_Sources__c' 'Data Sources' 32768 3
$fields += New-LongTextField 'Agent_Deployment_Request__c' 'Success_Metrics__c' 'Success Metrics' 32768 4
$fields += New-LookupField 'Agent_Deployment_Request__c' 'Agent__c' 'Agent' 'Agent_Registry__c' 'Deployment Requests' 'Deployment_Requests'
$fields += New-LookupField 'Agent_Deployment_Request__c' 'Template__c' 'Template' 'Agent_Template__c' 'Deployment Requests' 'Template_Deployment_Requests'
$fields += New-LookupField 'Agent_Deployment_Request__c' 'Requested_By__c' 'Requested By' 'User' 'Requested Agent Deployments' 'Requested_Agent_Deployments'
$fields += New-LookupField 'Agent_Deployment_Request__c' 'Approver__c' 'Approver' 'User' 'Approved Agent Deployments' 'Approved_Agent_Deployments'
$fields += New-PicklistField 'Agent_Deployment_Request__c' 'Status__c' 'Status' @('Draft', 'Submitted', 'Approved', 'Rejected', 'Deploying', 'Live', 'Failed') 'Draft'
$fields += New-LongTextField 'Agent_Deployment_Request__c' 'Requested_Actions__c' 'Requested Actions' 32768 5
$fields += New-LongTextField 'Agent_Deployment_Request__c' 'Business_Justification__c' 'Business Justification' 32768 5
$fields += New-PicklistField 'Agent_Deployment_Request__c' 'Deployment_Mode__c' 'Deployment Mode' @('Manual', 'External Runner', 'MuleSoft') 'Manual'
$fields += New-DateTimeField 'Agent_Deployment_Request__c' 'Submitted_At__c' 'Submitted At'
$fields += New-DateTimeField 'Agent_Deployment_Request__c' 'Approved_At__c' 'Approved At'
$fields += New-DateTimeField 'Agent_Deployment_Request__c' 'Deployed_At__c' 'Deployed At'

$fields += New-LookupField 'Agent_Deployment_Log__c' 'Deployment_Request__c' 'Deployment Request' 'Agent_Deployment_Request__c' 'Deployment Logs' 'Deployment_Logs'
$fields += New-TextField 'Agent_Deployment_Log__c' 'Step_Name__c' 'Step Name' 120
$fields += New-PicklistField 'Agent_Deployment_Log__c' 'Status__c' 'Status' @('Started', 'Success', 'Failed', 'Warning') 'Started'
$fields += New-LongTextField 'Agent_Deployment_Log__c' 'Message__c' 'Message' 32768 6
$fields += New-TextField 'Agent_Deployment_Log__c' 'External_Job_Id__c' 'External Job Id' 120
$fields += New-DateTimeField 'Agent_Deployment_Log__c' 'Logged_At__c' 'Logged At'

$fields += New-LookupField 'Agent_Action_Log__c' 'Agent__c' 'Agent' 'Agent_Registry__c' 'Action Logs' 'Action_Logs'
$fields += New-LookupField 'Agent_Action_Log__c' 'Agent_Run__c' 'Agent Run' 'Agent_Run__c' 'Action Logs' 'Run_Action_Logs'
$fields += New-TextField 'Agent_Action_Log__c' 'Action_Name__c' 'Action Name' 120
$fields += New-PicklistField 'Agent_Action_Log__c' 'Policy_Result__c' 'Policy Result' @('Allowed', 'Blocked', 'Approval Required', 'Failed') 'Allowed'
$fields += New-TextField 'Agent_Action_Log__c' 'Target_System__c' 'Target System' 120
$fields += New-LongTextField 'Agent_Action_Log__c' 'Request_Summary__c' 'Request Summary' 32768 5
$fields += New-LongTextField 'Agent_Action_Log__c' 'Response_Summary__c' 'Response Summary' 32768 5
$fields += New-DateTimeField 'Agent_Action_Log__c' 'Logged_At__c' 'Logged At'

foreach ($object in $objects) {
    Write-CustomObject -Object $object
}

foreach ($field in $fields) {
    Write-Field -Field $field
}

$layoutFieldsByObject = @{
    'Agent_Registry__c' = @(
        'Name',
        'Agent_Type__c',
        'Business_Owner__c'
    )
    'Agent_Deployment_Request__c' = @(
        'Use_Case_Name__c',
        'Category__c',
        'Use_Case_Description__c',
        'Business_Problem__c',
        'Desired_Outcome__c',
        'Target_Users__c',
        'Data_Sources__c',
        'Success_Metrics__c',
        'Requested_Actions__c',
        'Business_Justification__c',
        'Template__c'
    )
}

foreach ($object in $objects) {
    $objectFields = @($fields | Where-Object { $_.Object -eq $object.Api })
    Write-Layout -Object $object -ObjectFields $objectFields
}

$layoutAssignmentsXml = ($objects | ForEach-Object {
    $layoutName = "$($_.Api)-$($_.Label) Layout"
@"
    <layoutAssignments>
        <layout>$layoutName</layout>
    </layoutAssignments>
"@
}) -join [Environment]::NewLine

$adminProfileXml = @"
<?xml version="1.0" encoding="UTF-8"?>
<Profile xmlns="$MetadataNs">
$layoutAssignmentsXml
</Profile>
"@
Write-MetadataFile -RelativePath 'profiles/Admin.profile-meta.xml' -Content $adminProfileXml

$tabApis = @('R4A_Workspace') + ($objects | ForEach-Object { $_.Api })

$workspaceTab = @"
<?xml version="1.0" encoding="UTF-8"?>
<CustomTab xmlns="$MetadataNs">
    <description>Main ROI-4-AgentForce workspace.</description>
    <label>ROI Workspace</label>
    <lwcComponent>r4aWorkspace</lwcComponent>
    <motif>Custom19: Wrench</motif>
</CustomTab>
"@
Write-MetadataFile -RelativePath 'tabs/R4A_Workspace.tab-meta.xml' -Content $workspaceTab

foreach ($object in $objects) {
    $tabXml = @"
<?xml version="1.0" encoding="UTF-8"?>
<CustomTab xmlns="$MetadataNs">
    <customObject>true</customObject>
    <motif>Custom18: Form</motif>
</CustomTab>
"@
    Write-MetadataFile -RelativePath "tabs/$($object.Api).tab-meta.xml" -Content $tabXml
}

$tabsXml = ($tabApis | ForEach-Object { "    <tabs>$_</tabs>" }) -join [Environment]::NewLine
$applicationXml = @"
<?xml version="1.0" encoding="UTF-8"?>
<CustomApplication xmlns="$MetadataNs">
    <formFactors>Large</formFactors>
    <formFactors>Small</formFactors>
    <isNavAutoTempTabsDisabled>false</isNavAutoTempTabsDisabled>
    <isNavPersonalizationDisabled>true</isNavPersonalizationDisabled>
    <label>ROI-4-AgentForce</label>
    <navType>Standard</navType>
$tabsXml
    <uiType>Lightning</uiType>
</CustomApplication>
"@
Write-MetadataFile -RelativePath 'applications/ROI_4_AgentForce.app-meta.xml' -Content $applicationXml

function Get-ObjectPermissionsXml {
    param(
        [string]$ObjectApi,
        [bool]$Create,
        [bool]$Delete,
        [bool]$Edit,
        [bool]$Read
    )

    $createValue = $Create.ToString().ToLower()
    $deleteValue = $Delete.ToString().ToLower()
    $editValue = $Edit.ToString().ToLower()
    $readValue = $Read.ToString().ToLower()
    return @"
    <objectPermissions>
        <allowCreate>$createValue</allowCreate>
        <allowDelete>$deleteValue</allowDelete>
        <allowEdit>$editValue</allowEdit>
        <allowRead>$readValue</allowRead>
        <modifyAllRecords>false</modifyAllRecords>
        <object>$ObjectApi</object>
        <viewAllRecords>false</viewAllRecords>
    </objectPermissions>
"@
}

function Get-FieldPermissionsXml {
    param(
        [hashtable]$Field,
        [bool]$Editable
    )

    $editableValue = $Editable.ToString().ToLower()
    return @"
    <fieldPermissions>
        <editable>$editableValue</editable>
        <field>$($Field.Object).$($Field.Api)</field>
        <readable>true</readable>
    </fieldPermissions>
"@
}

function Write-PermissionSet {
    param(
        [string]$ApiName,
        [string]$Label,
        [string]$Description,
        [bool]$CanCreate,
        [bool]$CanDelete,
        [bool]$CanEdit,
        [bool]$CanRead,
        [bool]$DefaultApp
    )

    $objectPermissions = ($objects | ForEach-Object {
        Get-ObjectPermissionsXml -ObjectApi $_.Api -Create $CanCreate -Delete $CanDelete -Edit $CanEdit -Read $CanRead
    }) -join [Environment]::NewLine
    $fieldPermissions = ($fields | ForEach-Object {
        Get-FieldPermissionsXml -Field $_ -Editable $CanEdit
    }) -join [Environment]::NewLine
    $tabSettings = ($tabApis | ForEach-Object {
@"
    <tabSettings>
        <tab>$_</tab>
        <visibility>Visible</visibility>
    </tabSettings>
"@
    }) -join [Environment]::NewLine

    $permissionSetXml = @"
<?xml version="1.0" encoding="UTF-8"?>
<PermissionSet xmlns="$MetadataNs">
    <applicationVisibilities>
        <application>ROI_4_AgentForce</application>
        <visible>true</visible>
    </applicationVisibilities>
    <classAccesses>
        <apexClass>R4ADashboardController</apexClass>
        <enabled>true</enabled>
    </classAccesses>
    <classAccesses>
        <apexClass>R4AFormulaValidator</apexClass>
        <enabled>true</enabled>
    </classAccesses>
    <description>$(Escape-Xml $Description)</description>
$fieldPermissions
    <hasActivationRequired>false</hasActivationRequired>
    <label>$(Escape-Xml $Label)</label>
$objectPermissions
$tabSettings
</PermissionSet>
"@

    Write-MetadataFile -RelativePath "permissionsets/$ApiName.permissionset-meta.xml" -Content $permissionSetXml
}

Write-PermissionSet `
    -ApiName 'ROI_4_AgentForce_Business_Admin' `
    -Label 'ROI-4-AgentForce Business Admin' `
    -Description 'Create and maintain agent requests, templates, runs, policies, and ROI records.' `
    -CanCreate $true `
    -CanDelete $false `
    -CanEdit $true `
    -CanRead $true `
    -DefaultApp $true

Write-PermissionSet `
    -ApiName 'ROI_4_AgentForce_AgentForce_Admin' `
    -Label 'ROI-4-AgentForce AgentForce Admin' `
    -Description 'Administer approvals, deployment requests, deployment logs, and runtime governance records.' `
    -CanCreate $true `
    -CanDelete $true `
    -CanEdit $true `
    -CanRead $true `
    -DefaultApp $true

Write-PermissionSet `
    -ApiName 'ROI_4_AgentForce_Read_Only' `
    -Label 'ROI-4-AgentForce Read Only' `
    -Description 'Read ROI-4-AgentForce agent governance, run metrics, and ROI result records.' `
    -CanCreate $false `
    -CanDelete $false `
    -CanEdit $false `
    -CanRead $true `
    -DefaultApp $false

Write-Host "Generated ROI-4-AgentForce v1 metadata in $DefaultRoot"
