Id currentUserId = UserInfo.getUserId();

Agent_ROI_Template__c salesRoiTemplate = [
    SELECT Id
    FROM Agent_ROI_Template__c
    WHERE Name = 'Sales Agent ROI'
    LIMIT 1
];

List<Agent_Registry__c> existingAgents = [
    SELECT Id, Name
    FROM Agent_Registry__c
    WHERE Agent_API_Name__c = 'Sales_Lead_Qualification_Agent'
    LIMIT 1
];

Agent_Registry__c agent;
if (existingAgents.isEmpty()) {
    agent = new Agent_Registry__c(
        Name = 'Sales Lead Qualification Agent',
        Agent_API_Name__c = 'Sales_Lead_Qualification_Agent',
        Agentforce_Agent_Id__c = 'demo-sales-lead-qualification',
        Agent_Type__c = 'Sales',
        Status__c = 'Live',
        Business_Owner__c = currentUserId,
        AgentForce_Admin__c = currentUserId,
        ROI_Template__c = salesRoiTemplate.Id,
        Current_Version__c = '1.0',
        Last_Deployed_At__c = System.now()
    );
    insert agent;
} else {
    agent = existingAgents[0];
}

agent.Business_Purpose__c = 'Help sales teams qualify inbound leads, enrich account context, and route high-potential prospects faster.';
agent.Capabilities__c = 'Qualifies inbound leads; enriches account and contact context; creates seller follow-up summaries; routes qualified prospects; escalates pricing exceptions.';
agent.Usage_Instructions__c = 'Use this demo catalog entry to understand the expected Agent Registry shape. After a real Agentforce agent is linked, business users can open this registry record to find launch and access details.';
agent.Is_Discoverable__c = true;
update agent;

List<Agent_Action_Policy__c> existingPolicies = [
    SELECT Id
    FROM Agent_Action_Policy__c
    WHERE Agent__c = :agent.Id
];
if (existingPolicies.isEmpty()) {
    insert new List<Agent_Action_Policy__c>{
        new Agent_Action_Policy__c(
            Name = 'Allow Account Context Enrichment',
            Agent__c = agent.Id,
            Action_Name__c = 'Enrich Account Context',
            Policy_Type__c = 'Allow',
            Is_Active__c = true,
            Reason__c = 'Allows the agent to collect CRM context for lead qualification.'
        ),
        new Agent_Action_Policy__c(
            Name = 'Require Approval for Meeting Booking',
            Agent__c = agent.Id,
            Action_Name__c = 'Book Meeting',
            Policy_Type__c = 'Require Approval',
            Is_Active__c = true,
            Reason__c = 'Meeting booking should be reviewed until the process is validated.'
        )
    };
}

Date periodStart = Date.newInstance(2026, 4, 27);
List<Agent_Run__c> existingRuns = [
    SELECT Id
    FROM Agent_Run__c
    WHERE Agent__c = :agent.Id
        AND Run_Start__c >= :DateTime.newInstance(periodStart, Time.newInstance(0, 0, 0, 0))
        AND Run_Start__c < :DateTime.newInstance(periodStart.addDays(7), Time.newInstance(0, 0, 0, 0))
    LIMIT 1
];

if (existingRuns.isEmpty()) {
    insert new List<Agent_Run__c>{
        new Agent_Run__c(
            Agent__c = agent.Id,
            Run_Start__c = DateTime.newInstance(2026, 4, 27, 10, 15, 0),
            Run_End__c = DateTime.newInstance(2026, 4, 27, 10, 16, 0),
            Duration_MS__c = 60000,
            Status__c = 'Success',
            Channel__c = 'Salesforce',
            User__c = currentUserId,
            Input_Summary__c = 'Qualified inbound software evaluation lead.',
            Output_Summary__c = 'Lead qualified and routed to sales owner.',
            Cost__c = 8,
            Revenue_Influenced__c = 2500,
            Cost_Saved__c = 120
        ),
        new Agent_Run__c(
            Agent__c = agent.Id,
            Run_Start__c = DateTime.newInstance(2026, 4, 29, 14, 30, 0),
            Run_End__c = DateTime.newInstance(2026, 4, 29, 14, 31, 0),
            Duration_MS__c = 62000,
            Status__c = 'Success',
            Channel__c = 'Salesforce',
            User__c = currentUserId,
            Input_Summary__c = 'Enriched prospect account context.',
            Output_Summary__c = 'Created summary for seller follow-up.',
            Cost__c = 7,
            Revenue_Influenced__c = 1800,
            Cost_Saved__c = 95
        ),
        new Agent_Run__c(
            Agent__c = agent.Id,
            Run_Start__c = DateTime.newInstance(2026, 5, 1, 9, 45, 0),
            Run_End__c = DateTime.newInstance(2026, 5, 1, 9, 46, 0),
            Duration_MS__c = 71000,
            Status__c = 'Escalated',
            Channel__c = 'Salesforce',
            User__c = currentUserId,
            Input_Summary__c = 'Prospect requested pricing exception.',
            Output_Summary__c = 'Escalated to sales manager for approval.',
            Escalated__c = true,
            Cost__c = 6,
            Revenue_Influenced__c = 0,
            Cost_Saved__c = 60
        )
    };
}

List<Agent_Run__c> demoRuns = [
    SELECT Id, Run_Start__c
    FROM Agent_Run__c
    WHERE Agent__c = :agent.Id
    ORDER BY Run_Start__c
];

if (!demoRuns.isEmpty()) {
    Set<Id> demoRunIds = new Set<Id>();
    for (Agent_Run__c demoRun : demoRuns) {
        demoRunIds.add(demoRun.Id);
    }

    Integer existingMetricCount = [
        SELECT COUNT()
        FROM Agent_Run_Metric__c
        WHERE Agent_Run__c IN :demoRunIds
    ];

    if (existingMetricCount == 0) {
        List<Agent_Run_Metric__c> metricsToInsert = new List<Agent_Run_Metric__c>();
        Integer runIndex = 0;
        for (Agent_Run__c demoRun : demoRuns) {
            Decimal timeSaved = runIndex == 0 ? 18 : runIndex == 1 ? 14 : 8;
            Decimal meetingsBooked = runIndex == 0 ? 2 : runIndex == 1 ? 1 : 0;
            Decimal opportunitiesAssisted = runIndex == 0 ? 3 : runIndex == 1 ? 2 : 1;

            metricsToInsert.add(new Agent_Run_Metric__c(
                Agent_Run__c = demoRun.Id,
                Metric_Name__c = 'Time_Saved_Minutes',
                Metric_Value__c = timeSaved,
                Metric_Unit__c = 'Minutes'
            ));
            metricsToInsert.add(new Agent_Run_Metric__c(
                Agent_Run__c = demoRun.Id,
                Metric_Name__c = 'Meetings_Booked',
                Metric_Value__c = meetingsBooked,
                Metric_Unit__c = 'Count'
            ));
            metricsToInsert.add(new Agent_Run_Metric__c(
                Agent_Run__c = demoRun.Id,
                Metric_Name__c = 'Opportunities_Assisted',
                Metric_Value__c = opportunitiesAssisted,
                Metric_Unit__c = 'Count'
            ));
            runIndex++;
        }
        insert metricsToInsert;
    }
}

List<Agent_Deployment_Request__c> existingRequests = [
    SELECT Id
    FROM Agent_Deployment_Request__c
    WHERE Agent__c = :agent.Id
    LIMIT 1
];
if (existingRequests.isEmpty()) {
    insert new Agent_Deployment_Request__c(
        Agent__c = agent.Id,
        Requested_By__c = currentUserId,
        Approver__c = currentUserId,
        Status__c = 'Live',
        Requested_Actions__c = 'Enrich Account Context; Book Meeting with approval',
        Business_Justification__c = 'Demo agent used to show ROI-4-AgentForce registry, governance, run tracking, and ROI views.',
        Deployment_Mode__c = 'Manual',
        Submitted_At__c = System.now().addDays(-8),
        Approved_At__c = System.now().addDays(-7),
        Deployed_At__c = System.now().addDays(-6)
    );
}

System.debug('Created or verified demo agent: ' + agent.Id + ' / ' + agent.Name);
