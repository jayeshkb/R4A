Agent_Template__c salesTemplate = [
    SELECT Id
    FROM Agent_Template__c
    WHERE Template_Type__c = 'Sales'
        AND Is_Active__c = TRUE
    ORDER BY CreatedDate ASC
    LIMIT 1
];

List<Agent_Deployment_Request__c> existingRequests = [
    SELECT Id
    FROM Agent_Deployment_Request__c
    WHERE Use_Case_Name__c = 'Lead Scoring & Prioritization'
    LIMIT 1
];

Agent_Deployment_Request__c request = existingRequests.isEmpty()
    ? new Agent_Deployment_Request__c()
    : existingRequests[0];

request.Use_Case_Name__c = 'Lead Scoring & Prioritization';
request.Category__c = 'Sales';
request.Use_Case_Description__c = 'Predictive AI scores and prioritizes leads based on likelihood to convert.';
request.Business_Problem__c = 'Sales team lacks clarity on which leads to pursue first.';
request.Desired_Outcome__c = 'Give sellers a prioritized lead queue with explainable score drivers so they focus on high-potential leads.';
request.Target_Users__c = 'Sales representatives, SDRs, and sales managers.';
request.Data_Sources__c = 'Lead, Account, Contact, Opportunity, Campaign, and Activity history.';
request.Success_Metrics__c = 'Lead conversion rate lift, time to first touch, accepted lead rate, meetings booked, and revenue influenced.';
request.Requested_Actions__c = 'Score leads, explain the score drivers, prioritize sales follow-up, and alert lead owners for high-priority leads.';
request.Business_Justification__c = 'Improves sales prioritization and focuses effort on leads most likely to convert.';
request.Template__c = salesTemplate.Id;

upsert request;

request = [
    SELECT Id, Name, Agent__c, Status__c, Template__r.Name
    FROM Agent_Deployment_Request__c
    WHERE Id = :request.Id
];

if (request.Agent__c != null) {
    update new Agent_Registry__c(
        Id = request.Agent__c,
        Business_Purpose__c = 'Help sellers identify which leads to pursue first using predictive scoring and prioritization.',
        Capabilities__c = 'Scores leads; explains score drivers; prioritizes follow-up; alerts owners for high-priority leads.',
        Usage_Instructions__c = 'Track this requested agent through approval. Once a real Agentforce agent is created and linked, this registry entry becomes the business catalog record.',
        Is_Discoverable__c = true
    );
}

System.debug('Lead scoring request: ' + request.Id + ' ' + request.Name + ' status=' + request.Status__c + ' template=' + request.Template__r.Name + ' agent=' + request.Agent__c);
