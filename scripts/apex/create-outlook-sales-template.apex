Id currentUserId = UserInfo.getUserId();

List<Agent_ROI_Template__c> existingRoiTemplates = [
    SELECT Id
    FROM Agent_ROI_Template__c
    WHERE Name = 'Outlook Sales Follow-up ROI'
    LIMIT 1
];

Agent_ROI_Template__c roiTemplate = existingRoiTemplates.isEmpty()
    ? new Agent_ROI_Template__c(Name = 'Outlook Sales Follow-up ROI')
    : existingRoiTemplates[0];
roiTemplate.Template_Type__c = 'Sales';
roiTemplate.Formula_Text__c = '(Revenue_Influenced + (Time_Saved_Minutes * Seller_Cost_Per_Minute) + Cost_Saved - Operating_Cost) / Operating_Cost';
roiTemplate.Description__c = 'ROI model for an Outlook-integrated sales follow-up agent. Tracks influenced revenue, seller time saved, manual effort avoided, and operating cost.';
roiTemplate.Is_Default__c = false;
roiTemplate.Is_Active__c = true;
roiTemplate.Validation_Status__c = 'Valid';
roiTemplate.Validation_Message__c = 'Seeded complex Outlook sales follow-up formula.';
roiTemplate.Last_Validated_At__c = System.now();
upsert roiTemplate;

List<Agent_Template__c> existingAgentTemplates = [
    SELECT Id
    FROM Agent_Template__c
    WHERE Name = 'Outlook Sales Follow-up Agent Template'
    LIMIT 1
];

Agent_Template__c agentTemplate = existingAgentTemplates.isEmpty()
    ? new Agent_Template__c(Name = 'Outlook Sales Follow-up Agent Template')
    : existingAgentTemplates[0];
agentTemplate.Template_Type__c = 'Sales';
agentTemplate.Description__c = 'Complex template for a sales agent that reads Outlook context, drafts follow-up emails, checks calendar availability, and logs Salesforce follow-up work with approval gates.';
agentTemplate.Is_Active__c = true;
agentTemplate.Default_ROI_Template__c = roiTemplate.Id;
upsert agentTemplate;

Map<String, Map<String, String>> variableSpecs = new Map<String, Map<String, String>>{
    'Revenue_Influenced' => new Map<String, String>{ 'object' => 'Agent_Run__c', 'field' => 'Revenue_Influenced__c', 'aggregation' => 'Sum', 'description' => 'Sales pipeline or closed revenue influenced by agent follow-up.' },
    'Cost_Saved' => new Map<String, String>{ 'object' => 'Agent_Run__c', 'field' => 'Cost_Saved__c', 'aggregation' => 'Sum', 'description' => 'Manual work avoided by automated research, drafting, or routing.' },
    'Operating_Cost' => new Map<String, String>{ 'object' => 'Agent_Run__c', 'field' => 'Cost__c', 'aggregation' => 'Sum', 'description' => 'Agent runtime, platform, and integration operating cost.' },
    'Time_Saved_Minutes' => new Map<String, String>{ 'object' => 'Agent_Run_Metric__c', 'field' => 'Metric_Value__c', 'aggregation' => 'Sum', 'description' => 'Seller time saved by summarizing Outlook and Salesforce context.' },
    'Seller_Cost_Per_Minute' => new Map<String, String>{ 'object' => 'Agent_Run_Metric__c', 'field' => 'Metric_Value__c', 'aggregation' => 'Average', 'description' => 'Estimated loaded seller cost per minute.' },
    'Followups_Sent' => new Map<String, String>{ 'object' => 'Agent_Run_Metric__c', 'field' => 'Metric_Value__c', 'aggregation' => 'Sum', 'description' => 'Approved follow-up emails sent or queued.' },
    'Meetings_Booked' => new Map<String, String>{ 'object' => 'Agent_Run_Metric__c', 'field' => 'Metric_Value__c', 'aggregation' => 'Sum', 'description' => 'Meetings booked after Outlook-assisted follow-up.' }
};

Map<String, Agent_ROI_Variable__c> existingVariablesByName = new Map<String, Agent_ROI_Variable__c>();
for (Agent_ROI_Variable__c variableRecord : [
    SELECT Id, Variable_Name__c
    FROM Agent_ROI_Variable__c
    WHERE Agent_ROI_Template__c = :roiTemplate.Id
        AND Variable_Name__c IN :variableSpecs.keySet()
]) {
    existingVariablesByName.put(variableRecord.Variable_Name__c, variableRecord);
}

List<Agent_ROI_Variable__c> variablesToUpsert = new List<Agent_ROI_Variable__c>();
for (String variableName : variableSpecs.keySet()) {
    Map<String, String> spec = variableSpecs.get(variableName);
    Agent_ROI_Variable__c variableRecord = existingVariablesByName.containsKey(variableName)
        ? existingVariablesByName.get(variableName)
        : new Agent_ROI_Variable__c();
    variableRecord.Name = variableName;
    variableRecord.Agent_ROI_Template__c = roiTemplate.Id;
    variableRecord.Variable_Name__c = variableName;
    variableRecord.Source_Object__c = spec.get('object');
    variableRecord.Source_Field__c = spec.get('field');
    variableRecord.Aggregation__c = spec.get('aggregation');
    variableRecord.Description__c = spec.get('description');
    variablesToUpsert.add(variableRecord);
}
upsert variablesToUpsert;

List<Map<String, Object>> taskSpecs = new List<Map<String, Object>>{
    new Map<String, Object>{
        'Name' => 'Outlook Sales - Summarize Recent Emails',
        'Action_Type__c' => 'Enrich',
        'Description__c' => 'Summarize recent Outlook email context for the lead, contact, or account before creating a recommendation.',
        'Requires_Admin_Review__c' => false
    },
    new Map<String, Object>{
        'Name' => 'Outlook Sales - Check Calendar Availability',
        'Action_Type__c' => 'Middleware',
        'Description__c' => 'Check Outlook calendar availability before proposing meeting times.',
        'Requires_Admin_Review__c' => false
    },
    new Map<String, Object>{
        'Name' => 'Outlook Sales - Draft Follow-up Email',
        'Action_Type__c' => 'Middleware',
        'Description__c' => 'Draft a personalized Outlook follow-up email using CRM, lead score, and recent email context.',
        'Requires_Admin_Review__c' => true
    },
    new Map<String, Object>{
        'Name' => 'Outlook Sales - Create Salesforce Follow-up Task',
        'Action_Type__c' => 'Route',
        'Description__c' => 'Create or update a Salesforce task so the seller has a tracked next step.',
        'Requires_Admin_Review__c' => false
    },
    new Map<String, Object>{
        'Name' => 'Outlook Sales - Human Approval Before Send',
        'Action_Type__c' => 'Approval',
        'Description__c' => 'Require a seller or Agentforce admin to approve any outbound email before it is sent.',
        'Requires_Admin_Review__c' => true
    }
};

Set<String> taskNames = new Set<String>();
for (Map<String, Object> spec : taskSpecs) {
    taskNames.add(String.valueOf(spec.get('Name')));
}

Map<String, Agent_Task_Template__c> existingTasksByName = new Map<String, Agent_Task_Template__c>();
for (Agent_Task_Template__c taskRecord : [
    SELECT Id, Name
    FROM Agent_Task_Template__c
    WHERE Name IN :taskNames
]) {
    existingTasksByName.put(taskRecord.Name, taskRecord);
}

List<Agent_Task_Template__c> tasksToUpsert = new List<Agent_Task_Template__c>();
for (Map<String, Object> spec : taskSpecs) {
    String taskName = String.valueOf(spec.get('Name'));
    Agent_Task_Template__c taskRecord = existingTasksByName.containsKey(taskName)
        ? existingTasksByName.get(taskName)
        : new Agent_Task_Template__c();
    taskRecord.Name = taskName;
    taskRecord.Agent_Template__c = agentTemplate.Id;
    taskRecord.Action_Type__c = String.valueOf(spec.get('Action_Type__c'));
    taskRecord.Description__c = String.valueOf(spec.get('Description__c'));
    taskRecord.Is_Predefined__c = true;
    taskRecord.Requires_Admin_Review__c = (Boolean) spec.get('Requires_Admin_Review__c');
    tasksToUpsert.add(taskRecord);
}
upsert tasksToUpsert;

List<Agent_Registry__c> existingAgents = [
    SELECT Id, Status__c, Business_Owner__c, AgentForce_Admin__c, Current_Version__c
    FROM Agent_Registry__c
    WHERE Agent_API_Name__c = 'Outlook_Sales_Followup_Agent'
    LIMIT 1
];

Agent_Registry__c agent = existingAgents.isEmpty()
    ? new Agent_Registry__c(Name = 'Outlook Sales Follow-up Agent')
    : existingAgents[0];
agent.Agent_API_Name__c = 'Outlook_Sales_Followup_Agent';
agent.Agent_Type__c = 'Sales';
agent.Business_Purpose__c = 'Help sales users follow up faster by combining Salesforce lead context with Outlook email and calendar context.';
agent.Capabilities__c = 'Summarizes recent Outlook email context; checks calendar availability; drafts personalized follow-up email; creates Salesforce follow-up tasks; requires approval before outbound send.';
agent.Usage_Instructions__c = 'Use this registry entry to evaluate the Outlook-integrated sales follow-up pattern. The real Agentforce agent must be created in Agentforce Builder and linked here before business users can launch it.';
agent.Is_Discoverable__c = true;
if (String.isBlank(agent.Status__c)) {
    agent.Status__c = 'Draft';
}
if (agent.Business_Owner__c == null) {
    agent.Business_Owner__c = currentUserId;
}
if (agent.AgentForce_Admin__c == null) {
    agent.AgentForce_Admin__c = currentUserId;
}
agent.ROI_Template__c = roiTemplate.Id;
agent.Current_Version__c = String.isBlank(agent.Current_Version__c) ? '0.1' : agent.Current_Version__c;
upsert agent;

List<Map<String, String>> policySpecs = new List<Map<String, String>>{
    new Map<String, String>{ 'name' => 'Outlook - Read Mail Context', 'action' => 'Read Outlook Mail Context', 'policy' => 'Allow', 'reason' => 'Read-only email context is allowed for enrichment after Microsoft Graph permissions are configured.' },
    new Map<String, String>{ 'name' => 'Outlook - Read Calendar Availability', 'action' => 'Read Outlook Calendar Availability', 'policy' => 'Allow', 'reason' => 'Read-only calendar availability is allowed for meeting suggestions.' },
    new Map<String, String>{ 'name' => 'Outlook - Draft Email', 'action' => 'Draft Outlook Email', 'policy' => 'Require Approval', 'reason' => 'Drafts can be generated, but a human should review before send.' },
    new Map<String, String>{ 'name' => 'Outlook - Send Email', 'action' => 'Send Outlook Email', 'policy' => 'Block', 'reason' => 'Outbound send remains blocked until OAuth scopes, consent, and approval workflow are configured.' },
    new Map<String, String>{ 'name' => 'Salesforce - Create Follow-up Task', 'action' => 'Create Salesforce Follow-up Task', 'policy' => 'Allow', 'reason' => 'Creating tracked Salesforce follow-up work is allowed.' }
};

Set<String> policyActions = new Set<String>();
for (Map<String, String> spec : policySpecs) {
    policyActions.add(spec.get('action'));
}

Map<String, Agent_Action_Policy__c> existingPoliciesByAction = new Map<String, Agent_Action_Policy__c>();
for (Agent_Action_Policy__c policyRecord : [
    SELECT Id, Action_Name__c
    FROM Agent_Action_Policy__c
    WHERE Agent__c = :agent.Id
        AND Action_Name__c IN :policyActions
]) {
    existingPoliciesByAction.put(policyRecord.Action_Name__c, policyRecord);
}

List<Agent_Action_Policy__c> policiesToUpsert = new List<Agent_Action_Policy__c>();
for (Map<String, String> spec : policySpecs) {
    String actionName = spec.get('action');
    Agent_Action_Policy__c policyRecord = existingPoliciesByAction.containsKey(actionName)
        ? existingPoliciesByAction.get(actionName)
        : new Agent_Action_Policy__c();
    policyRecord.Name = spec.get('name');
    policyRecord.Agent__c = agent.Id;
    policyRecord.Action_Name__c = actionName;
    policyRecord.Policy_Type__c = spec.get('policy');
    policyRecord.Is_Active__c = true;
    policyRecord.Reason__c = spec.get('reason');
    policiesToUpsert.add(policyRecord);
}
upsert policiesToUpsert;

List<Agent_Deployment_Request__c> existingRequests = [
    SELECT Id
    FROM Agent_Deployment_Request__c
    WHERE Use_Case_Name__c = 'Outlook Sales Follow-up Assistant'
    LIMIT 1
];

Agent_Deployment_Request__c request = existingRequests.isEmpty()
    ? new Agent_Deployment_Request__c()
    : existingRequests[0];
request.Use_Case_Name__c = 'Outlook Sales Follow-up Assistant';
request.Category__c = 'Sales';
request.Use_Case_Description__c = 'Agent assists sales users by reviewing recent Outlook conversations, checking calendar context, drafting follow-up email, and creating Salesforce follow-up tasks.';
request.Business_Problem__c = 'Sales reps lose time switching between Salesforce and Outlook, miss conversation context, and delay follow-up after lead scoring or customer replies.';
request.Desired_Outcome__c = 'Improve follow-up speed and quality while keeping outbound email under human approval.';
request.Target_Users__c = 'Sales development representatives, account executives, and sales managers.';
request.Data_Sources__c = 'Salesforce Lead, Contact, Account, Opportunity, Task; Microsoft Outlook mail and calendar through Microsoft Graph.';
request.Success_Metrics__c = 'Time saved per follow-up, follow-ups sent, meetings booked, influenced revenue, seller approval rate, blocked-send count.';
request.Requested_Actions__c = 'Summarize Outlook email context; check calendar availability; draft follow-up email; create Salesforce task; require approval before send.';
request.Business_Justification__c = 'This template demonstrates a richer Agentforce governance pattern with external system context, approval gates, ROI variables, and action policies.';
request.Template__c = agentTemplate.Id;
request.Agent__c = agent.Id;
request.Requested_By__c = currentUserId;
request.Approver__c = currentUserId;
request.Status__c = 'Submitted';
request.Deployment_Mode__c = 'External Runner';
upsert request;

List<Agent_Deployment_Log__c> existingLogs = [
    SELECT Id
    FROM Agent_Deployment_Log__c
    WHERE Deployment_Request__c = :request.Id
        AND Step_Name__c = 'Outlook template prepared'
    LIMIT 1
];

if (existingLogs.isEmpty()) {
    insert new Agent_Deployment_Log__c(
        Deployment_Request__c = request.Id,
        Step_Name__c = 'Outlook template prepared',
        Status__c = 'Success',
        Message__c = 'Created ROI template, agent template, task templates, registry skeleton, and action policies. Actual Agentforce agent and Outlook OAuth configuration are still required.',
        Logged_At__c = System.now()
    );
}

System.debug('Created or verified Outlook Sales Follow-up template. Agent Registry Id=' + agent.Id + ', Request Id=' + request.Id);
