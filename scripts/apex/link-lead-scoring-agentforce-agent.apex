Agent_Registry__c registry = [
    SELECT Id,
        Name,
        Agent_API_Name__c,
        Agentforce_Agent_Id__c,
        Status__c,
        Capabilities__c,
        Usage_Instructions__c,
        Current_Version__c,
        Last_Deployed_At__c,
        Is_Discoverable__c
    FROM Agent_Registry__c
    WHERE Name = 'Lead Scoring & Prioritization'
    LIMIT 1
];

registry.Agent_API_Name__c = 'Lead_Scoring_Prioritization_Agent';
registry.Agentforce_Agent_Id__c = '0Xxg5000000kYTJCA2';
registry.Status__c = 'Live';
registry.Current_Version__c = '1.0';
registry.Last_Deployed_At__c = System.now();
registry.Is_Discoverable__c = true;
registry.Capabilities__c = 'Queries Salesforce lead records; summarizes score drivers; reviews activity timelines; recommends next best follow-up; identifies urgent leads; supports ROI analysis using Salesforce aggregate queries.';
registry.Usage_Instructions__c = 'This registry entry is linked to the real Agentforce agent Lead_Scoring_Prioritization_Agent. Use it for lead priority review, score-driver explanation, next-best-action guidance, urgent lead identification, and ROI impact analysis. The active Agentforce BotDefinition Id is 0Xxg5000000kYTJCA2.';

update registry;

System.debug('Linked Agent Registry ' + registry.Id + ' to Agentforce BotDefinition 0Xxg5000000kYTJCA2.');
