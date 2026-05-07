@IsTest
private class R4AAgentLifecycleServiceTest {
    @IsTest
    static void defaultsAgentRegistryFieldsFromBusinessInput() {
        Agent_ROI_Template__c salesTemplate = new Agent_ROI_Template__c(
            Name = 'Default Sales ROI',
            Template_Type__c = 'Sales',
            Formula_Text__c = '(Revenue_Influenced + Cost_Saved - Operating_Cost) / Operating_Cost',
            Is_Default__c = true,
            Is_Active__c = true
        );
        insert salesTemplate;

        Agent_Registry__c agent = new Agent_Registry__c(
            Name = 'Sales Identify Key Contacts',
            Agent_Type__c = 'Sales'
        );
        insert agent;

        Agent_Registry__c savedAgent = [
            SELECT Agent_API_Name__c, Business_Owner__c, Current_Version__c, ROI_Template__c, Status__c
            FROM Agent_Registry__c
            WHERE Id = :agent.Id
        ];

        System.assertEquals('Sales_Identify_Key_Contacts', savedAgent.Agent_API_Name__c);
        System.assertEquals(UserInfo.getUserId(), savedAgent.Business_Owner__c);
        System.assertEquals('0.1', savedAgent.Current_Version__c);
        System.assertEquals(salesTemplate.Id, savedAgent.ROI_Template__c);
        System.assertEquals('Draft', savedAgent.Status__c);
    }

    @IsTest
    static void deploymentRequestStatusDrivesAgentLifecycle() {
        Agent_Registry__c agent = new Agent_Registry__c(
            Name = 'Service Answer Agent',
            Agent_Type__c = 'Service'
        );
        insert agent;

        Agent_Deployment_Request__c request = new Agent_Deployment_Request__c(
            Agent__c = agent.Id,
            Status__c = 'Submitted',
            Requested_Actions__c = 'Answer customer policy questions',
            Business_Justification__c = 'Reduce repetitive support work'
        );
        insert request;

        Agent_Deployment_Request__c submittedRequest = [
            SELECT Requested_By__c, Submitted_At__c
            FROM Agent_Deployment_Request__c
            WHERE Id = :request.Id
        ];
        Agent_Registry__c submittedAgent = [
            SELECT Status__c
            FROM Agent_Registry__c
            WHERE Id = :agent.Id
        ];
        System.assertEquals(UserInfo.getUserId(), submittedRequest.Requested_By__c);
        System.assertNotEquals(null, submittedRequest.Submitted_At__c);
        System.assertEquals('Submitted', submittedAgent.Status__c);

        request.Status__c = 'Approved';
        update request;

        Agent_Deployment_Request__c approvedRequest = [
            SELECT Approver__c, Approved_At__c
            FROM Agent_Deployment_Request__c
            WHERE Id = :request.Id
        ];
        Agent_Registry__c approvedAgent = [
            SELECT AgentForce_Admin__c, Status__c
            FROM Agent_Registry__c
            WHERE Id = :agent.Id
        ];
        System.assertEquals(UserInfo.getUserId(), approvedRequest.Approver__c);
        System.assertNotEquals(null, approvedRequest.Approved_At__c);
        System.assertEquals(UserInfo.getUserId(), approvedAgent.AgentForce_Admin__c);
        System.assertEquals('Approved', approvedAgent.Status__c);

        request.Status__c = 'Live';
        update request;

        Agent_Deployment_Request__c liveRequest = [
            SELECT Deployed_At__c
            FROM Agent_Deployment_Request__c
            WHERE Id = :request.Id
        ];
        Agent_Registry__c liveAgent = [
            SELECT Current_Version__c, Last_Deployed_At__c, Status__c
            FROM Agent_Registry__c
            WHERE Id = :agent.Id
        ];
        System.assertNotEquals(null, liveRequest.Deployed_At__c);
        System.assertEquals('1.0', liveAgent.Current_Version__c);
        System.assertNotEquals(null, liveAgent.Last_Deployed_At__c);
        System.assertEquals('Live', liveAgent.Status__c);
    }

    @IsTest
    static void businessRequestCreatesAgentAndUsesCategoryTemplate() {
        Agent_ROI_Template__c salesRoiTemplate = new Agent_ROI_Template__c(
            Name = 'Sales Request ROI',
            Template_Type__c = 'Sales',
            Formula_Text__c = '(Revenue_Influenced + Cost_Saved - Operating_Cost) / Operating_Cost',
            Is_Default__c = true,
            Is_Active__c = true
        );
        insert salesRoiTemplate;

        Agent_Template__c salesTemplate = new Agent_Template__c(
            Name = 'Sales Agent Template',
            Template_Type__c = 'Sales',
            Is_Active__c = true,
            Default_ROI_Template__c = salesRoiTemplate.Id
        );
        insert salesTemplate;

        Agent_Deployment_Request__c request = new Agent_Deployment_Request__c(
            Use_Case_Name__c = 'Lead Scoring & Prioritization',
            Category__c = 'Sales',
            Use_Case_Description__c = 'Predictively score and prioritize leads.',
            Business_Problem__c = 'Sales team lacks clarity on which leads to pursue.',
            Requested_Actions__c = 'Score leads, explain score drivers, and prioritize follow-up.',
            Business_Justification__c = 'Focus sellers on the highest-potential leads.'
        );
        insert request;

        Agent_Deployment_Request__c savedRequest = [
            SELECT Agent__c, Category__c, Requested_By__c, Status__c, Submitted_At__c, Template__c
            FROM Agent_Deployment_Request__c
            WHERE Id = :request.Id
        ];
        Agent_Registry__c createdAgent = [
            SELECT Agent_Type__c, Name, ROI_Template__c, Status__c
            FROM Agent_Registry__c
            WHERE Id = :savedRequest.Agent__c
        ];

        System.assertEquals('Sales', savedRequest.Category__c);
        System.assertEquals(UserInfo.getUserId(), savedRequest.Requested_By__c);
        System.assertEquals('Submitted', savedRequest.Status__c);
        System.assertNotEquals(null, savedRequest.Submitted_At__c);
        System.assertEquals(salesTemplate.Id, savedRequest.Template__c);
        System.assertEquals('Lead Scoring & Prioritization', createdAgent.Name);
        System.assertEquals('Sales', createdAgent.Agent_Type__c);
        System.assertEquals(salesRoiTemplate.Id, createdAgent.ROI_Template__c);
        System.assertEquals('Submitted', createdAgent.Status__c);
    }

    @IsTest
    static void rejectedRequestMarksAgentRejected() {
        Agent_Registry__c agent = new Agent_Registry__c(
            Name = 'Rejected Candidate Agent',
            Agent_Type__c = 'Operations'
        );
        insert agent;

        insert new Agent_Deployment_Request__c(
            Agent__c = agent.Id,
            Status__c = 'Rejected',
            Business_Justification__c = 'Not aligned with current process'
        );

        Agent_Registry__c rejectedAgent = [
            SELECT Status__c
            FROM Agent_Registry__c
            WHERE Id = :agent.Id
        ];
        System.assertEquals('Rejected', rejectedAgent.Status__c);
    }
}
