@IsTest
private class R4ADashboardControllerTest {
    @IsTest
    static void returnsAgentAndRunMetricsForWindow() {
        Agent_Registry__c requestAgent = new Agent_Registry__c(
            Name = 'Requested Service Agent',
            Agent_Type__c = 'Service'
        );
        insert requestAgent;
        insert new Agent_Deployment_Request__c(
            Agent__c = requestAgent.Id,
            Use_Case_Name__c = 'Service Deflection',
            Category__c = 'Service',
            Status__c = 'Submitted',
            Requested_Actions__c = 'Deflect common customer questions',
            Business_Justification__c = 'Reduce repetitive service work'
        );

        Agent_Registry__c agent = new Agent_Registry__c(
            Name = 'Service Deflection Agent',
            Agent_Type__c = 'Service',
            Status__c = 'Live'
        );
        insert agent;

        Date startDate = Date.newInstance(2026, 4, 27);
        Date endDate = Date.newInstance(2026, 5, 3);
        insert new Agent_Run__c(
            Agent__c = agent.Id,
            Run_Start__c = DateTime.newInstance(startDate, Time.newInstance(10, 0, 0, 0)),
            Status__c = 'Success',
            Channel__c = 'Salesforce',
            Cost__c = 10,
            Cost_Saved__c = 100,
            Revenue_Influenced__c = 0
        );

        Test.startTest();
        R4ADashboardController.DashboardData data = R4ADashboardController.getDashboardData(startDate, endDate);
        Test.stopTest();

        System.assertEquals(2, data.totalAgents);
        System.assertEquals(1, data.liveAgents);
        System.assertEquals(1, data.totalRuns);
        System.assertEquals(1, data.successfulRuns);
        System.assertEquals(Decimal.valueOf(900), data.aggregateRoiValue);
        Set<String> agentNames = new Set<String>();
        for (R4ADashboardController.AgentSummary summary : data.agents) {
            agentNames.add(summary.name);
        }
        System.assert(agentNames.contains('Service Deflection Agent'));
        System.assertEquals(1, data.pendingDeploymentRequests);
        System.assertEquals('Service Deflection', data.requests[0].useCaseName);
        System.assertEquals('Submitted', data.requests[0].status);
    }

    @IsTest
    static void swapsReversedDateWindow() {
        Test.startTest();
        R4ADashboardController.DashboardData data = R4ADashboardController.getDashboardData(
            Date.newInstance(2026, 5, 3),
            Date.newInstance(2026, 4, 27)
        );
        Test.stopTest();

        System.assertEquals(Date.newInstance(2026, 4, 27), data.periodStart);
        System.assertEquals(Date.newInstance(2026, 5, 3), data.periodEnd);
    }

    @IsTest
    static void defaultsToRollingWeekIncludingToday() {
        Test.startTest();
        R4ADashboardController.DashboardData data = R4ADashboardController.getDashboardData(null, null);
        Test.stopTest();

        System.assertEquals(Date.today().addDays(-6), data.periodStart);
        System.assertEquals(Date.today(), data.periodEnd);
    }
}
