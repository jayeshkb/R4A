# ROI-4-AgentForce Product Architecture

This document captures the current design discussion for building `ROI-4-AgentForce` as a Salesforce app that helps business users govern, measure, and deploy Agentforce agents.

## Product Goal

`ROI-4-AgentForce` is a Salesforce-native app for business-led Agentforce governance and ROI tracking.

The app should let business admins:

- View a centralized library of available Salesforce Agentforce agents.
- Click into each agent and see performance for the last seven days by default.
- Change the reporting time window to review other periods.
- See ROI calculated from agent-specific or template-based ROI criteria.
- Configure new agent requests using templates.
- Submit agent requests for AgentForce Admin approval.
- Deploy approved agents so they become live and working.
- Track every agent run and use run data for metrics, ROI, summaries, and audit.

## Scope Decision

This app is focused on **Salesforce Agentforce agents only**.

Future integrations such as HubSpot, MuleSoft, or middleware are possible, but v1 should live inside Salesforce and focus on Salesforce Agentforce governance.

## Packaging Direction

The app should be built so it can eventually be installed in any Salesforce org, like an AppExchange app.

Recommended package direction:

- For internal development/pilot: unlocked package is acceptable.
- For AppExchange/marketplace readiness: use a second-generation managed package, or managed 2GP.
- The package should have a namespace.
- The package should include app metadata, custom objects, permission sets, LWCs, Apex, flows, templates, and packaged configuration records where appropriate.

Important packaging principles:

- Do not hard-code customer-specific agents.
- Do not hard-code secrets, tokens, org IDs, or instance URLs.
- Do not hard-code customer org-specific Agentforce agent IDs.
- Store reusable defaults as custom metadata or package data.
- Store customer runtime data in custom objects.
- Keep installable package metadata independent from demo org data.

Recommended org separation:

| Org | Purpose |
| --- | --- |
| Retail Banking Demo Org | Demo data, API examples, use-case demos. |
| ROI-4-AgentForce Dev/Packaging Org | Build the packageable app. |
| Subscriber Test Org | Install package as a customer would. |

The banking org can later become a subscriber/demo org where `ROI-4-AgentForce` is installed.

## App Name

Final app name:

```text
ROI-4-AgentForce
```

## User Personas

Primary user:

- Business admin user who is not a Salesforce admin.

Approval user:

- AgentForce Admin, configured as a user or role.

Future personas:

- Executive viewer.
- Compliance/audit reviewer.
- Agent owner.
- Platform admin.

## Default Reporting Window

Default performance view should use the **last seven days, including today**.

Example: If today is Wednesday, May 6, 2026, the default reporting window is:

```text
Thursday, April 30, 2026 through Wednesday, May 6, 2026
```

Users should be able to choose another time window.

## High-Level Modules

### 1. Agent Library

Centralized catalog of available, requested, approved, deployed, and retired Agentforce agents.

Core capabilities:

- View all agents.
- Filter by type, status, owner, and template.
- Open an agent detail page.
- See recent performance and ROI.
- See deployment status and approval history.

### 2. Performance Tracking

Every agent execution should create an `Agent_Run__c` record.

Run data can then be aggregated into daily, weekly, monthly, or custom-window metrics.

Core capabilities:

- Store every run/cycle/session.
- Track result, duration, success/failure, escalation, cost, revenue, savings, and other metrics.
- Use run records to calculate summaries and ROI.

### 3. ROI Templates and Formula Validation

Each agent should have its own ROI formula, usually inherited from a template and then overridden if needed.

Templates should exist for both:

- Sales agents.
- Service agents.

Formula should be simple and validated before activation.

Example formula:

```text
((Cost_Saved + Revenue_Influenced) - Operating_Cost) / Operating_Cost
```

Recommended v1 formula rules:

- Allow only configured variable names.
- Allow only basic operators: `+`, `-`, `*`, `/`, `(`, `)`.
- Optionally allow simple functions later: `ROUND`, `MIN`, `MAX`, `IF`.
- Do not allow arbitrary Apex execution.
- Do not allow SOQL in formula text.
- Do not allow references to fields outside the selected template.
- Validate syntax before saving or approval.
- Provide formula preview with sample values.

### 4. Business-Led Agent Configuration

Business admins should configure agent requests through templates.

They can:

- Select a Sales or Service template.
- Choose predefined actions.
- Request brand-new actions.
- Configure business rules and task behavior.
- Submit for AgentForce Admin approval.

Example agent tasks/actions:

- Block action.
- Require approval.
- Enrich context.
- Call middleware.
- Route to agent.
- Escalate to human.

### 5. Approval and Deployment

Agent creation should not happen for every idea. Business users submit requests, and AgentForce Admin approves.

Desired lifecycle:

```text
Draft -> Submitted -> Pending AgentForce Admin Approval -> Approved -> Deploying -> Live -> Retired
```

### Business Form vs System-Owned Fields

The create forms should ask business users only for intent. Lifecycle and deployment state should be owned by rules and automation, not by data entry.

For `Agent_Registry__c`, users provide:

- Agent name.
- Agent type.
- Business owner.

The system determines:

- `Status__c`: starts as `Draft`, then moves through submitted, approved, rejected, deploying, live, failed, or retired states from request/deployment events.
- `Agent_API_Name__c`: generated from the display name unless an integration provides one.
- `ROI_Template__c`: selected from the default active ROI template for the agent type.
- `Current_Version__c`: starts as a draft version and becomes the live version when deployment succeeds.
- `Agentforce_Agent_Id__c` and `Last_Deployed_At__c`: filled by the deployment process.
- `AgentForce_Admin__c`: set from the approving admin.

For `Agent_Deployment_Request__c`, users provide:

- Use case name.
- Category.
- Use case description.
- Business problem.
- Desired outcome.
- Target users.
- Data sources.
- Success metrics.
- Requested actions.
- Business justification.

The system determines requester, status timestamps, approver, deployment mode defaults, deployed timestamp, corresponding agent lifecycle status, the related Agent Registry record, and the default template when the user leaves template blank.

Example request:

| Field | Example |
| --- | --- |
| Category | Sales |
| Use Case Name | Lead Scoring & Prioritization |
| Use Case Description | Predictively score and prioritize leads based on likelihood to convert. |
| Business Problem | Sales team lacks clarity on which leads to pursue. |
| Desired Outcome | Give sellers a prioritized lead queue with explainable score drivers. |
| Target Users | Sales reps, SDRs, sales managers. |
| Data Sources | Lead, Account, Contact, Opportunity, Campaign, Activity history. |
| Success Metrics | Conversion rate lift, time to first touch, accepted lead rate, revenue influenced. |
| Requested Actions | Score leads, explain score drivers, prioritize follow-up, alert owners for high-priority leads. |
| Business Justification | Focus sellers on high-potential leads and improve pipeline conversion. |

For this example, `Category = Sales` maps to the active Sales agent template and Sales ROI template unless a more specific template is selected.

On approval, the goal is that the agent becomes live and working.

Recommended v1 deployment pattern:

- Salesforce app stores the request/configuration/approval state.
- Approval triggers a deployment request.
- A deployment runner uses Agentforce DX / Salesforce CLI / Agentforce APIs where appropriate.
- Testing API runs validation tests after deployment.
- If tests pass, `Agent_Registry__c.Status__c` becomes `Live`.
- If tests fail, status becomes `Deployment Failed`, with logs available.

Important Agentforce note:

Agentforce agents are metadata-driven. Salesforce docs mention metadata such as `AiAuthoringBundle`, `Bot`, and `BotVersion`. Hand-editing retrieved Agentforce metadata can be risky, so the deployment process must be controlled and tested.

### 6. Control Layer

For v1, control layer should live inside Salesforce.

Responsibilities:

- Store allowed actions.
- Store blocked actions.
- Store actions requiring approval.
- Log outbound integration requests.
- Log failures and retries.
- Track escalation to human.
- Provide audit trail.

Future direction:

- If MuleSoft or another middleware becomes available, move or extend enforcement through middleware.
- Salesforce remains the configuration, approval, dashboard, and audit surface.

## Recommended Custom Object Model

### Agent_Registry__c

Stores one logical agent.

Suggested fields:

| Field | Type | Notes |
| --- | --- | --- |
| Name | Text | Agent display name. |
| Agent_API_Name__c | Text | Agentforce API/developer name when known. |
| Agentforce_Agent_Id__c | Text | Runtime/deployed agent identifier if available. |
| Agent_Type__c | Picklist | Sales, Service, Operations, Other. |
| Status__c | Picklist | Draft, Pending Approval, Approved, Deploying, Live, Deployment Failed, Retired. |
| Business_Owner__c | Lookup(User) | Business owner. |
| AgentForce_Admin__c | Lookup(User) | Approver/admin owner. |
| ROI_Template__c | Lookup(Agent_ROI_Template__c) | Default ROI template. |
| Current_Version__c | Text/Number | Active version. |
| Last_Deployed_At__c | DateTime | Last deployment timestamp. |

### Agent_Template__c

Stores reusable Sales or Service agent templates.

Suggested fields:

| Field | Type | Notes |
| --- | --- | --- |
| Name | Text | Template name. |
| Template_Type__c | Picklist | Sales, Service. |
| Description__c | Long Text | Business-facing description. |
| Is_Active__c | Checkbox | Whether users can select it. |
| Default_ROI_Template__c | Lookup | Suggested ROI template. |

### Agent_Task_Template__c

Stores tasks/actions included in or available for an agent template.

Suggested fields:

| Field | Type | Notes |
| --- | --- | --- |
| Name | Text | Task name. |
| Agent_Template__c | Lookup | Parent template. |
| Action_Type__c | Picklist | Block, Approval, Enrich, Middleware, Route, Escalate, Other. |
| Description__c | Long Text | What the task does. |
| Is_Predefined__c | Checkbox | Predefined vs requested. |
| Requires_Admin_Review__c | Checkbox | Whether admin review is required. |

### Agent_Action_Policy__c

Stores runtime/control policies.

Suggested fields:

| Field | Type | Notes |
| --- | --- | --- |
| Name | Text | Policy name. |
| Agent__c | Lookup(Agent_Registry__c) | Target agent. |
| Action_Name__c | Text | Action or operation. |
| Policy_Type__c | Picklist | Allow, Block, Require Approval, Log Only. |
| Is_Active__c | Checkbox | Policy active flag. |
| Reason__c | Long Text | Business/compliance reason. |

### Agent_Run__c

Stores every agent run/cycle/session.

Suggested fields:

| Field | Type | Notes |
| --- | --- | --- |
| Name | Auto Number/Text | Run identifier. |
| Agent__c | Lookup(Agent_Registry__c) | Agent that ran. |
| Run_Start__c | DateTime | Start time. |
| Run_End__c | DateTime | End time. |
| Duration_MS__c | Number | Runtime duration. |
| Status__c | Picklist | Success, Failed, Escalated, Blocked, Partial. |
| Channel__c | Picklist | Salesforce, Agent API, Chat, Other. |
| User__c | Lookup(User) | Initiating user if applicable. |
| Input_Summary__c | Long Text | Optional non-sensitive summary. |
| Output_Summary__c | Long Text | Optional non-sensitive summary. |
| Error_Message__c | Long Text | Error detail if failed. |
| Escalated__c | Checkbox | Whether escalated. |
| Cost__c | Currency | Estimated agent run cost. |
| Revenue_Influenced__c | Currency | Optional sales metric. |
| Cost_Saved__c | Currency | Optional service/ops metric. |

### Agent_Run_Metric__c

Stores metric values linked to a run.

Suggested fields:

| Field | Type | Notes |
| --- | --- | --- |
| Agent_Run__c | Lookup(Agent_Run__c) | Parent run. |
| Metric_Name__c | Text | Metric key. |
| Metric_Value__c | Number | Numeric metric value. |
| Metric_Unit__c | Text/Picklist | Count, Currency, Seconds, Percent. |

### Agent_ROI_Template__c

Stores ROI template definitions.

Suggested fields:

| Field | Type | Notes |
| --- | --- | --- |
| Name | Text | Template name. |
| Template_Type__c | Picklist | Sales, Service, Operations. |
| Formula_Text__c | Long Text | Simple formula expression. |
| Description__c | Long Text | How ROI is interpreted. |
| Is_Default__c | Checkbox | Default for template type. |
| Is_Active__c | Checkbox | Available for use. |
| Last_Validated_At__c | DateTime | Last syntax validation. |
| Validation_Status__c | Picklist | Valid, Invalid, Not Validated. |
| Validation_Message__c | Long Text | Formula validation detail. |

### Agent_ROI_Variable__c

Defines formula variables allowed for an ROI template.

Suggested fields:

| Field | Type | Notes |
| --- | --- | --- |
| Agent_ROI_Template__c | Lookup | Parent template. |
| Variable_Name__c | Text | Example: Cost_Saved. |
| Source_Object__c | Text | Example: Agent_Run__c. |
| Source_Field__c | Text | Example: Cost_Saved__c. |
| Aggregation__c | Picklist | Sum, Average, Count, Min, Max. |
| Description__c | Long Text | Business definition. |

### Agent_ROI_Result__c

Stores calculated ROI for an agent and time window.

Suggested fields:

| Field | Type | Notes |
| --- | --- | --- |
| Agent__c | Lookup(Agent_Registry__c) | Agent measured. |
| ROI_Template__c | Lookup | Formula/template used. |
| Period_Start__c | Date | Start date. |
| Period_End__c | Date | End date. |
| Formula_Text__c | Long Text | Formula snapshot. |
| ROI_Value__c | Percent/Number | Calculated ROI. |
| Cost_Saved__c | Currency | Aggregated value. |
| Revenue_Influenced__c | Currency | Aggregated value. |
| Operating_Cost__c | Currency | Aggregated value. |
| Calculated_At__c | DateTime | Timestamp. |
| Calculation_Status__c | Picklist | Success, Failed. |
| Calculation_Message__c | Long Text | Errors/warnings. |

### Agent_Deployment_Request__c

Stores business request and approval status.

Suggested fields:

| Field | Type | Notes |
| --- | --- | --- |
| Name | Text/Auto Number | Request number. |
| Agent__c | Lookup(Agent_Registry__c) | Target or proposed agent. |
| Template__c | Lookup(Agent_Template__c) | Selected template. |
| Requested_By__c | Lookup(User) | Business requester. |
| Approver__c | Lookup(User) | AgentForce Admin. |
| Status__c | Picklist | Draft, Submitted, Approved, Rejected, Deploying, Live, Failed. |
| Requested_Actions__c | Long Text | Summary of requested actions. |
| Business_Justification__c | Long Text | Why agent is needed. |
| Deployment_Mode__c | Picklist | Manual, Runner, MuleSoft. |
| Submitted_At__c | DateTime | Submission timestamp. |
| Approved_At__c | DateTime | Approval timestamp. |
| Deployed_At__c | DateTime | Deployment timestamp. |

### Agent_Deployment_Log__c

Stores deployment/test/activation logs.

Suggested fields:

| Field | Type | Notes |
| --- | --- | --- |
| Deployment_Request__c | Lookup | Parent request. |
| Step_Name__c | Text | Build, Deploy, Test, Activate. |
| Status__c | Picklist | Started, Success, Failed, Warning. |
| Message__c | Long Text | Log message. |
| External_Job_Id__c | Text | Deployment runner job id. |
| Logged_At__c | DateTime | Timestamp. |

### Agent_Action_Log__c

Stores control-layer audit events.

Suggested fields:

| Field | Type | Notes |
| --- | --- | --- |
| Agent__c | Lookup(Agent_Registry__c) | Agent involved. |
| Agent_Run__c | Lookup(Agent_Run__c) | Related run if known. |
| Action_Name__c | Text | Action requested. |
| Policy_Result__c | Picklist | Allowed, Blocked, Approval Required, Failed. |
| Target_System__c | Picklist/Text | Salesforce, HubSpot, Middleware, Other. |
| Request_Summary__c | Long Text | Non-sensitive request summary. |
| Response_Summary__c | Long Text | Non-sensitive response summary. |
| Logged_At__c | DateTime | Timestamp. |

## UI Recommendation

Start with Lightning Record Pages and list views for fast buildout, plus a few LWCs where the experience needs to be guided.

Recommended v1 screens:

1. Agent Library home page.
2. Agent Detail page with last-seven-days metrics and ROI.
3. Agent Request wizard.
4. ROI Template editor with formula validation and preview.
5. AgentForce Admin approval/deployment console.
6. Run and action log viewer.

This keeps the app useful quickly while still allowing richer custom UI in later rollouts.

## Formula Validation Approach

Recommended Apex service:

```text
RoiFormulaValidator
```

Responsibilities:

- Tokenize formula text.
- Check parentheses balance.
- Check allowed operators.
- Check allowed variable names against `Agent_ROI_Variable__c`.
- Reject unknown symbols.
- Reject SOQL/Apex-like syntax.
- Return validation status and message.
- Optionally evaluate formula with sample values.

Recommended result shape:

```json
{
  "valid": true,
  "message": "Formula is valid.",
  "variables": ["Cost_Saved", "Revenue_Influenced", "Operating_Cost"]
}
```

## Deployment Runner Direction

Because approved requests should result in live agents, v1 should include a deployment runner concept.

Recommended flow:

```text
1. Business user submits Agent_Deployment_Request__c.
2. AgentForce Admin approves.
3. Salesforce creates deployment job/log record.
4. External runner receives or polls the request.
5. Runner uses Salesforce CLI / Agentforce DX / Agentforce APIs as appropriate.
6. Runner deploys/activates the agent.
7. Runner invokes Agentforce Testing API.
8. Runner updates deployment request and agent registry status.
```

The app should support future MuleSoft by abstracting deployment mode:

```text
Manual
External Runner
MuleSoft
```

## AppExchange / Managed Package Considerations

For marketplace readiness:

- Use managed 2GP package.
- Register a namespace early.
- Use permission sets instead of profiles.
- Enforce CRUD/FLS in Apex.
- Avoid SOQL injection.
- Avoid inline JavaScript and unsafe dynamic execution.
- Store any customer-owned integration secrets outside packaged code.
- Use Named Credentials or customer-managed configuration for integrations.
- Use custom metadata for package defaults/templates where appropriate.
- Keep runtime records in custom objects.
- Run Salesforce Code Analyzer before security review.
- Prepare install, upgrade, and uninstall documentation.

## Initial Templates

Create two v1 templates:

### Sales Agent Template

Example ROI variables:

- Revenue_Influenced.
- Opportunities_Assisted.
- Meetings_Booked.
- Time_Saved_Minutes.
- Operating_Cost.

Example formula:

```text
(Revenue_Influenced + Cost_Saved - Operating_Cost) / Operating_Cost
```

### Service Agent Template

Example ROI variables:

- Cases_Deflected.
- Average_Handle_Time_Saved.
- Cost_Per_Case.
- CSAT_Impact.
- Operating_Cost.

Example formula:

```text
((Cases_Deflected * Cost_Per_Case) - Operating_Cost) / Operating_Cost
```

## Open Implementation Questions

These should be resolved before building the full metadata package:

1. What namespace should be used? Example: `roi4af`, `r4af`, or another available namespace.
2. Should ROI formula values be stored as currency/number fields on `Agent_Run__c`, or always as name/value pairs in `Agent_Run_Metric__c`?
3. Should deployment approval use standard Salesforce Approval Process, Flow Orchestration, or custom status transitions in Apex?
4. Should AgentForce Admin be configured by custom metadata, custom setting, permission set, or role name?
5. What minimum Salesforce editions should the package support?
6. Should the package include sample data/templates by default, or provide a setup wizard to install sample templates?
7. Should package v1 include actual Agentforce deployment automation, or a deploy-runner interface plus manual runner implementation?

## Suggested Next Build Steps

1. Create a new Salesforce DX project for `ROI-4-AgentForce`.
2. Use a new packaging/development org, not the retail banking demo org.
3. Register namespace.
4. Create custom object metadata for the core model.
5. Create permission sets:
   - `ROI_4_AgentForce_Business_Admin`
   - `ROI_4_AgentForce_AgentForce_Admin`
   - `ROI_4_AgentForce_Read_Only`
6. Create Lightning app and tabs.
7. Create seed templates for Sales and Service.
8. Build Apex formula validator.
9. Build basic LWC dashboard/wizard.
10. Add deployment request lifecycle.
11. Add external deployment runner interface.
12. Package as unlocked for pilot, then managed 2GP for marketplace path.

## Helpful Official References

- Agentforce APIs and SDKs: https://developer.salesforce.com/docs/ai/agentforce/guide/get-started-agents.html
- Agentforce DX: https://developer.salesforce.com/docs/ai/agentforce/guide/agent-dx.html
- Agentforce metadata deployment: https://developer.salesforce.com/docs/ai/agentforce/guide/agent-dx-deploy-metadata.html
- Agentforce Testing API: https://developer.salesforce.com/docs/ai/agentforce/guide/testing-api.html
- Salesforce Code Analyzer for AppExchange Security Review: https://developer.salesforce.com/docs/platform/salesforce-code-analyzer/guide/appexchange.html
- Custom Metadata packaging/privacy: https://help.salesforce.com/s/articleView?id=platform.custommetadatatypes_protection.htm&type=5
