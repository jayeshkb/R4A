# ROI-4-AgentForce

ROI-4-AgentForce is a Salesforce-native app for governing Agentforce agent requests, registry records, run tracking, action controls, and ROI reporting.

The app is built as a Salesforce DX project under `force-app/main/default`. It includes custom objects, tabs, layouts, permission sets, Apex automation, a Lightning Web Component workspace, and Apex seed scripts.

## Current Org

- Target org alias/user: `jaynishbhanu.f957666bd2a2@agentforce.com`
- Org URL: `https://orgfarm-3c83225a5f-dev-ed.develop.my.salesforce.com`
- Lightning app: `ROI-4-AgentForce`
- Workspace tab: `R4A_Workspace`

## Business Flow

1. A business user creates an `Agent Deployment Request`.
2. The user enters the business-facing intake fields: use case, category, problem, desired outcome, users, data sources, actions, metrics, and justification.
3. Lifecycle automation defaults system-owned fields such as requested by, status, submitted date, template, and linked agent registry.
4. An `Agent Registry` record is created or updated to represent the logical agent.
5. Agent admins review the request, configure the real Agentforce agent, and update approval/deployment status.
6. Agent runs are captured in `Agent Run` and `Agent Run Metric`.
7. The ROI workspace summarizes recent requests, runs, costs, savings, influenced revenue, escalation counts, and ROI.

## Business Request Fields

Business users should focus on the deployment request, not the registry internals.

| Field | Purpose |
| --- | --- |
| `Use_Case_Name__c` | Business name for the requested agent use case. |
| `Category__c` | Sales, Service, Marketing, Operations, HR, IT, or Other. Used to select the default agent template. |
| `Use_Case_Description__c` | Plain-language summary of what the agent should do. |
| `Business_Problem__c` | Problem or inefficiency the agent should solve. |
| `Desired_Outcome__c` | Expected business outcome. |
| `Target_Users__c` | People or teams who will use the agent. |
| `Data_Sources__c` | Salesforce objects, systems, or documents the agent needs. |
| `Success_Metrics__c` | Metrics used to evaluate value. |
| `Requested_Actions__c` | Actions the agent may need to perform. |
| `Business_Justification__c` | Why the agent is worth building. |

System-owned fields should be defaulted or managed by automation and admins:

| Field | Owner |
| --- | --- |
| `Status__c` | Lifecycle automation and approval process. |
| `Requested_By__c` | Defaults to the current user. |
| `Submitted_At__c` | Set by lifecycle automation. |
| `Template__c` | Defaults from category when a matching active template exists. |
| `Agent__c` | Created or linked by lifecycle automation. |
| `Approver__c` | Approval routing or admin assignment. |
| `Deployment_Mode__c` | Admin/deployment process. |
| `Approved_At__c` | Approval process. |
| `Deployed_At__c` | Deployment process. |

## Example Request

Example scenario:

| Item | Value |
| --- | --- |
| Category | Sales |
| Use case name | Lead Scoring & Prioritization |
| Description | Sales team lacks clarity on which leads to pursue. |
| Business problem | Reps spend time on low-quality leads and miss high-potential leads. |
| Desired outcome | Use predictive scoring to prioritize leads most likely to convert. |
| Success metrics | Conversion rate lift, influenced revenue, meetings booked, time saved. |
| Requested actions | Score leads, explain score drivers, recommend next best action, notify owner. |

For this scenario, `Category = Sales` maps to the active Sales agent template and Sales ROI template when those seeded records are present.

## Component Inventory

### Salesforce App

| Component | Path |
| --- | --- |
| `ROI_4_AgentForce` Lightning app | `force-app/main/default/applications/ROI_4_AgentForce.app-meta.xml` |
| `R4A_Workspace` workspace tab | `force-app/main/default/tabs/R4A_Workspace.tab-meta.xml` |

### Lightning Web Component

| Component | Purpose |
| --- | --- |
| `r4aWorkspace` | Dashboard/workspace for recent requests, run metrics, ROI summary, and date filtering. |

Files:

- `force-app/main/default/lwc/r4aWorkspace/r4aWorkspace.html`
- `force-app/main/default/lwc/r4aWorkspace/r4aWorkspace.js`
- `force-app/main/default/lwc/r4aWorkspace/r4aWorkspace.css`
- `force-app/main/default/lwc/r4aWorkspace/r4aWorkspace.js-meta.xml`

The workspace date filter defaults to the rolling last 7 days including today.

### Apex

| Class | Purpose |
| --- | --- |
| `R4ADashboardController` | Supplies workspace dashboard data, default date range, agent summaries, request rows, and ROI summary. |
| `R4ADashboardControllerTest` | Tests dashboard data behavior. |
| `R4AAgentLifecycleService` | Defaults agent registry/request data, maps request status to agent status, creates registry records from requests, and assigns templates. |
| `R4AAgentLifecycleServiceTest` | Tests lifecycle defaults and request-to-agent creation. |
| `R4AFormulaValidator` | Validates safe ROI formula syntax and allowed variables. |
| `R4AFormulaValidatorTest` | Tests valid formulas, unknown variables, reserved keywords, and parenthesis validation. |

### Triggers

| Trigger | Purpose |
| --- | --- |
| `AgentDeploymentRequestTrigger` | Runs lifecycle defaults and registry creation for deployment requests. |
| `AgentRegistryTrigger` | Runs lifecycle defaults for agent registry records. |

### Permission Sets

| Permission Set | Intended User |
| --- | --- |
| `ROI_4_AgentForce_Business_Admin` | Business users/admins who create and manage agent requests. |
| `ROI_4_AgentForce_AgentForce_Admin` | Agentforce admins who review, configure, approve, deploy, and monitor agents. |
| `ROI_4_AgentForce_Read_Only` | View-only users. |
| `Lead_Scoring_Prioritization_Agent_Access` | Generated Agentforce bot user for the Lead Scoring agent. Grants read-only CRM object access and `View All` for Lead. |

### Profile Metadata

| Component | Purpose |
| --- | --- |
| `Admin.profile-meta.xml` | Admin profile metadata for app/object access support. |

### Scripts

| Script | Purpose |
| --- | --- |
| `scripts/generate-roi4af-v1.ps1` | Generator script used to create/update ROI-4-AgentForce metadata. |
| `scripts/apex/seed-roi4af-v1.apex` | Seeds ROI templates, agent templates, task templates, policies, and ROI variables. |
| `scripts/apex/create-demo-agent.apex` | Creates demo agent registry/run data. |
| `scripts/apex/create-lead-scoring-request.apex` | Creates the Lead Scoring & Prioritization example request. |
| `scripts/apex/create-outlook-sales-template.apex` | Creates the complex Outlook Sales Follow-up template, request, registry skeleton, ROI variables, task templates, and action policies. |
| `scripts/apex/link-lead-scoring-agentforce-agent.apex` | Links the Lead Scoring & Prioritization registry record to the real Agentforce agent created in the current org. |

### Documentation

| Document | Purpose |
| --- | --- |
| `docs/r4a.md` | Product architecture and design notes captured from the working conversation. |
| `README.md` | Project implementation map and command reference. |

## Custom Objects

| Object | Purpose |
| --- | --- |
| `Agent_Deployment_Request__c` | Business intake and approval/deployment tracking for requested agents. |
| `Agent_Registry__c` | Catalog/lifecycle record for each logical agent. |
| `Agent_Template__c` | Reusable agent templates by category/type. |
| `Agent_Task_Template__c` | Predefined/requestable tasks or actions associated with an agent template. |
| `Agent_ROI_Template__c` | ROI formula templates and validation status. |
| `Agent_ROI_Variable__c` | Allowed formula variable mappings to source objects and fields. |
| `Agent_ROI_Result__c` | Snapshot object for calculated ROI over a period. |
| `Agent_Run__c` | One execution/session/cycle of an agent. Stores key cost, savings, and revenue fields. |
| `Agent_Run_Metric__c` | Name/value metrics linked to a run. |
| `Agent_Action_Policy__c` | Controls for allowed/blocked/review-required agent actions. |
| `Agent_Action_Log__c` | Audit log for action attempts and policy results. |
| `Agent_Deployment_Log__c` | Deployment/test/activation log entries for requests. |

Each custom object has a matching tab and layout under:

- `force-app/main/default/tabs`
- `force-app/main/default/layouts`
- `force-app/main/default/objects`

## ROI Model

The current data model separates formula definition, variable mapping, raw run data, and ROI result snapshots.

| Layer | Object | Responsibility |
| --- | --- | --- |
| Formula definition | `Agent_ROI_Template__c` | Stores the formula text, template type, active/default flags, and validation status. |
| Variable mapping | `Agent_ROI_Variable__c` | Maps formula variables to source objects and fields. |
| Raw run data | `Agent_Run__c` and `Agent_Run_Metric__c` | Stores execution cost, savings, influenced revenue, and supporting metrics. |
| Snapshot result | `Agent_ROI_Result__c` | Intended to store calculated ROI by agent and period. |
| Dashboard summary | `R4ADashboardController` | Currently aggregates recent `Agent_Run__c` records directly. |

Important current behavior:

- `Revenue_Influenced`, `Cost_Saved`, and `Operating_Cost` are formula variables.
- `Revenue_Influenced` currently maps to `Agent_Run__c.Revenue_Influenced__c`.
- `Cost_Saved` currently maps to `Agent_Run__c.Cost_Saved__c`.
- `Operating_Cost` currently maps to `Agent_Run__c.Cost__c`.
- The workspace dashboard currently calculates ROI directly from `Agent_Run__c` totals.
- `R4AFormulaValidator` validates formula text, but the app does not yet dynamically evaluate `Agent_ROI_Template__c.Formula_Text__c`.
- `Agent_ROI_Result__c` exists for period snapshots, but no scheduled calculation service currently populates it automatically.

Current dashboard ROI calculation:

```text
((sum(Cost_Saved__c) + sum(Revenue_Influenced__c)) - sum(Cost__c)) / sum(Cost__c) * 100
```

## Seeded ROI Templates

### Sales Agent ROI

Formula:

```text
(Revenue_Influenced + Cost_Saved - Operating_Cost) / Operating_Cost
```

Seeded variable mappings:

| Variable | Source |
| --- | --- |
| `Revenue_Influenced` | `Agent_Run__c.Revenue_Influenced__c` |
| `Cost_Saved` | `Agent_Run__c.Cost_Saved__c` |
| `Operating_Cost` | `Agent_Run__c.Cost__c` |
| `Opportunities_Assisted` | `Agent_Run_Metric__c.Metric_Value__c` |
| `Meetings_Booked` | `Agent_Run_Metric__c.Metric_Value__c` |
| `Time_Saved_Minutes` | `Agent_Run_Metric__c.Metric_Value__c` |

### Service Agent ROI

Formula:

```text
((Cases_Deflected * Cost_Per_Case) - Operating_Cost) / Operating_Cost
```

Seeded variable mappings:

| Variable | Source |
| --- | --- |
| `Cases_Deflected` | `Agent_Run_Metric__c.Metric_Value__c` |
| `Average_Handle_Time_Saved` | `Agent_Run_Metric__c.Metric_Value__c` |
| `Cost_Per_Case` | `Agent_Run_Metric__c.Metric_Value__c` |
| `CSAT_Impact` | `Agent_Run_Metric__c.Metric_Value__c` |
| `Operating_Cost` | `Agent_Run__c.Cost__c` |

## Recommended Lead Scoring Formulas

These formulas are documented for the Lead Scoring & Prioritization use case. The basic Sales formula is seeded today. The additional formulas below should be added as new ROI templates or variants when the dynamic formula calculation service is implemented.

### Basic Lead Scoring ROI

```text
(Revenue_Influenced + Cost_Saved - Operating_Cost) / Operating_Cost
```

Use when the agent directly influences pipeline/revenue and reduces manual lead review cost.

### Lead Scoring With Seller Time Saved

```text
(Revenue_Influenced + (Time_Saved_Minutes * Seller_Cost_Per_Minute) - Operating_Cost) / Operating_Cost
```

Use when rep productivity and time savings are measurable.

Suggested variable mappings:

| Variable | Suggested Source |
| --- | --- |
| `Revenue_Influenced` | `Agent_Run__c.Revenue_Influenced__c` |
| `Time_Saved_Minutes` | `Agent_Run_Metric__c.Metric_Value__c` where `Metric_Name__c = 'Time_Saved_Minutes'` |
| `Seller_Cost_Per_Minute` | `Agent_Run_Metric__c.Metric_Value__c` where `Metric_Name__c = 'Seller_Cost_Per_Minute'` |
| `Operating_Cost` | `Agent_Run__c.Cost__c` |

### Lead Conversion Lift ROI

```text
(Incremental_Converted_Leads * Average_Deal_Value - Operating_Cost) / Operating_Cost
```

Use when value is measured by improved conversion volume.

Suggested variable mappings:

| Variable | Suggested Source |
| --- | --- |
| `Incremental_Converted_Leads` | `Agent_Run_Metric__c.Metric_Value__c` where `Metric_Name__c = 'Incremental_Converted_Leads'` |
| `Average_Deal_Value` | `Agent_Run_Metric__c.Metric_Value__c` where `Metric_Name__c = 'Average_Deal_Value'` |
| `Operating_Cost` | `Agent_Run__c.Cost__c` |

### Prioritization Productivity ROI

```text
((Meetings_Booked * Average_Meeting_Value) + Cost_Saved - Operating_Cost) / Operating_Cost
```

Use when value is measured by better prioritization and more qualified meetings.

Suggested variable mappings:

| Variable | Suggested Source |
| --- | --- |
| `Meetings_Booked` | `Agent_Run_Metric__c.Metric_Value__c` where `Metric_Name__c = 'Meetings_Booked'` |
| `Average_Meeting_Value` | `Agent_Run_Metric__c.Metric_Value__c` where `Metric_Name__c = 'Average_Meeting_Value'` |
| `Cost_Saved` | `Agent_Run__c.Cost_Saved__c` |
| `Operating_Cost` | `Agent_Run__c.Cost__c` |

## Formula Validation

`R4AFormulaValidator` supports lightweight validation for ROI formula text.

It checks:

- Formula text is present.
- Parentheses are balanced.
- Only safe arithmetic symbols are used.
- Reserved keywords are blocked.
- Variables are in the allowed variable list.

It does not currently:

- Evaluate formulas.
- Query data for variable values.
- Populate `Agent_ROI_Result__c`.
- Apply metric filters such as `Metric_Name__c = 'Meetings_Booked'`.

## Actual Agentforce Agent Handoff

The records in `Agent_Registry__c`, `Agent_Template__c`, and `Agent_Deployment_Request__c` are ROI-4-AgentForce governance records. They do not create the live Agentforce agent by themselves.

The actual Agentforce agent is created in Agentforce Studio / Agent Builder or with Agentforce DX. After the real agent exists, copy its API name or runtime identifier into:

- `Agent_Registry__c.Agent_API_Name__c`
- `Agent_Registry__c.Agentforce_Agent_Id__c`

### Current Real Agentforce Agent

The current org has one real Agentforce agent linked back to the ROI-4-AgentForce catalog.

| Catalog record | Agent API name | Agentforce id | Status |
| --- | --- | --- | --- |
| `Lead Scoring & Prioritization` | `Lead_Scoring_Prioritization_Agent` | `0Xxg5000000kYTJCA2` | `Live` |

Source artifacts created or retrieved for this agent:

- `specs/leadScoringPrioritizationAgent.yaml`
- `force-app/main/default/bots/Lead_Scoring_Prioritization_Agent`
- `force-app/main/default/genAiPlannerBundles/Lead_Scoring_Prioritization_Agent`
- `force-app/main/default/genAiPlugins/p_16jg5000000RnJB_*`
- `force-app/main/default/aiAuthoringBundles/Lead_Scoring_Prioritization_Agent`
- `force-app/main/default/permissionsets/Lead_Scoring_Prioritization_Agent_Access.permissionset-meta.xml`

The agent was created from the agent spec with `sf agent create`, then activated with `sf agent activate`. The Agent Script authoring bundle validates locally, but the current org returned `ERROR_HTTP_404` from the `sf agent publish authoring-bundle` endpoint, so the direct-create workflow is the working path for this org right now.

Access assigned to the generated Agentforce bot user:

- `Lead_Scoring_Prioritization_Agent_Access`
- `ROI_4_AgentForce_Read_Only`

Preview smoke test status:

- The active agent responds through `sf agent preview`.
- A targeted lead-list question still returns a data-access-style refusal, even after Lead object access and `View All Lead` were assigned. The next tuning step is in Agent Builder: verify the generated topic action for high-priority lead identification, confirm the Employee Copilot record-query action is enabled for Lead, and add a purpose-built Flow or Apex action if the standard generated action is not sufficient.

Recreate or update the Lead Scoring agent:

```powershell
sf agent generate agent-spec --type internal --role "Help sales users prioritize leads by predicting conversion likelihood, explaining score drivers, recommending next-best follow-up actions, and identifying high-priority leads that need immediate seller attention." --company-name "ROI-4-AgentForce" --company-description "ROI-4-AgentForce is an internal Salesforce application that catalogs Agentforce agents, manages business requests, tracks approval and lifecycle status, and measures ROI through revenue influenced, seller time saved, cost saved, and operating cost." --tone neutral --max-topics 5 --output-file specs/leadScoringPrioritizationAgent.yaml --target-org jaynishbhanu.f957666bd2a2@agentforce.com --force-overwrite
sf agent create --name "Lead Scoring Prioritization Agent" --api-name Lead_Scoring_Prioritization_Agent --spec specs/leadScoringPrioritizationAgent.yaml --target-org jaynishbhanu.f957666bd2a2@agentforce.com
sf agent activate --api-name Lead_Scoring_Prioritization_Agent --target-org jaynishbhanu.f957666bd2a2@agentforce.com
sf apex run --file scripts/apex/link-lead-scoring-agentforce-agent.apex --target-org jaynishbhanu.f957666bd2a2@agentforce.com
```

Useful Agentforce DX commands:

```powershell
sf org open authoring-bundle --target-org jaynishbhanu.f957666bd2a2@agentforce.com
sf agent generate agent-spec --target-org jaynishbhanu.f957666bd2a2@agentforce.com --type internal --role "Help sales users summarize Outlook email context, draft approved follow-up, check calendar availability, and create Salesforce follow-up tasks." --company-name "ROI-4-AgentForce Demo" --company-description "Salesforce-native Agentforce governance and ROI demo."
sf agent generate authoring-bundle --target-org jaynishbhanu.f957666bd2a2@agentforce.com --spec specs/agentSpec.yaml --name "Outlook Sales Follow-up Agent" --api-name Outlook_Sales_Followup_Agent
sf agent validate authoring-bundle --target-org jaynishbhanu.f957666bd2a2@agentforce.com --api-name Outlook_Sales_Followup_Agent
sf agent publish authoring-bundle --target-org jaynishbhanu.f957666bd2a2@agentforce.com --api-name Outlook_Sales_Followup_Agent
sf agent activate --target-org jaynishbhanu.f957666bd2a2@agentforce.com --api-name Outlook_Sales_Followup_Agent
sf org open agent --target-org jaynishbhanu.f957666bd2a2@agentforce.com --api-name Outlook_Sales_Followup_Agent
```

For Outlook or Microsoft 365 integration, the live Agentforce agent should call Salesforce actions that are backed by a controlled integration layer, such as Apex invocable methods, Apex REST actions, Flow actions, or an external middleware service that calls Microsoft Graph through approved OAuth credentials. The seeded action policy intentionally blocks direct email sending until OAuth scopes, consent, and human approval are configured.

## Useful Commands

Deploy the app metadata:

```powershell
sf project deploy start --source-dir force-app --target-org jaynishbhanu.f957666bd2a2@agentforce.com --test-level RunLocalTests --wait 30
```

Run a dry-run deployment:

```powershell
sf project deploy start --source-dir force-app --target-org jaynishbhanu.f957666bd2a2@agentforce.com --dry-run --test-level RunLocalTests --wait 30
```

Seed ROI templates, agent templates, task templates, action policies, and ROI variables:

```powershell
sf apex run --file scripts/apex/seed-roi4af-v1.apex --target-org jaynishbhanu.f957666bd2a2@agentforce.com
```

Create demo agent/run data:

```powershell
sf apex run --file scripts/apex/create-demo-agent.apex --target-org jaynishbhanu.f957666bd2a2@agentforce.com
```

Create the Lead Scoring & Prioritization request:

```powershell
sf apex run --file scripts/apex/create-lead-scoring-request.apex --target-org jaynishbhanu.f957666bd2a2@agentforce.com
```

Create the complex Outlook Sales Follow-up template/request:

```powershell
sf apex run --file scripts/apex/create-outlook-sales-template.apex --target-org jaynishbhanu.f957666bd2a2@agentforce.com
```

Assign an admin permission set:

```powershell
sf org assign permset --name ROI_4_AgentForce_AgentForce_Admin --target-org jaynishbhanu.f957666bd2a2@agentforce.com
```

Query seeded ROI templates:

```powershell
sf data query --query "SELECT Name, Template_Type__c, Formula_Text__c, Is_Active__c FROM Agent_ROI_Template__c ORDER BY Name" --target-org jaynishbhanu.f957666bd2a2@agentforce.com
```

## Known Gaps and Next Steps

| Gap | Recommended Next Step |
| --- | --- |
| Formula templates are stored and validated but not dynamically evaluated. | Build an ROI calculation service that resolves `Agent_ROI_Variable__c`, aggregates source values, evaluates formula text safely, and writes `Agent_ROI_Result__c`. |
| `Agent_ROI_Result__c` is not automatically populated. | Add scheduled/batch calculation for daily, weekly, and custom date ranges. |
| Approval/status changes are not yet a full approval process. | Add Salesforce approval process or custom actions for submit, approve, reject, deploy, and go live. |
| Agentforce deployment is not yet automated end to end. | Add deployment runner integration and write `Agent_Deployment_Log__c` entries. |
| `Agent_Run_Metric__c` mappings need metric-name filters. | Extend variable mappings to include filter criteria, or add dedicated metric definition metadata. |
| Business users need simpler forms. | Keep deployment request layouts business-facing and move registry/system fields to admin-only layouts. |

## Developer Notes

- Keep business intake on `Agent_Deployment_Request__c`.
- Keep lifecycle/system state on `Agent_Registry__c`.
- Store raw measurable values on `Agent_Run__c` when they are common across use cases.
- Store flexible name/value measurements on `Agent_Run_Metric__c`.
- Use `Agent_ROI_Template__c` and `Agent_ROI_Variable__c` to define how ROI should be calculated.
- Use `Agent_ROI_Result__c` for auditable calculated snapshots once the calculation service is added.
