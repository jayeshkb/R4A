public with sharing class R4ADashboardController {
    public class DashboardData {
        @AuraEnabled public Date periodStart { get; set; }
        @AuraEnabled public Date periodEnd { get; set; }
        @AuraEnabled public Integer totalAgents { get; set; }
        @AuraEnabled public Integer readyAgents { get; set; }
        @AuraEnabled public Integer liveAgents { get; set; }
        @AuraEnabled public Integer pendingDeploymentRequests { get; set; }
        @AuraEnabled public Integer totalRuns { get; set; }
        @AuraEnabled public Integer successfulRuns { get; set; }
        @AuraEnabled public Integer escalatedRuns { get; set; }
        @AuraEnabled public Decimal totalCost { get; set; }
        @AuraEnabled public Decimal totalCostSaved { get; set; }
        @AuraEnabled public Decimal totalRevenueInfluenced { get; set; }
        @AuraEnabled public Decimal aggregateRoiValue { get; set; }
        @AuraEnabled public List<AgentSummary> agents { get; set; }
        @AuraEnabled public List<RequestSummary> requests { get; set; }

        public DashboardData() {
            totalAgents = 0;
            readyAgents = 0;
            liveAgents = 0;
            pendingDeploymentRequests = 0;
            totalRuns = 0;
            successfulRuns = 0;
            escalatedRuns = 0;
            totalCost = 0;
            totalCostSaved = 0;
            totalRevenueInfluenced = 0;
            agents = new List<AgentSummary>();
            requests = new List<RequestSummary>();
        }
    }

    public class AgentSummary {
        @AuraEnabled public Id id { get; set; }
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public String status { get; set; }
        @AuraEnabled public String agentType { get; set; }
        @AuraEnabled public String agentApiName { get; set; }
        @AuraEnabled public String agentforceAgentId { get; set; }
        @AuraEnabled public String businessPurpose { get; set; }
        @AuraEnabled public String capabilities { get; set; }
        @AuraEnabled public String usageInstructions { get; set; }
        @AuraEnabled public String availability { get; set; }
        @AuraEnabled public Boolean hasAgentforceLink { get; set; }
        @AuraEnabled public Integer runCount { get; set; }
        @AuraEnabled public Integer successCount { get; set; }
        @AuraEnabled public Integer escalationCount { get; set; }
        @AuraEnabled public Decimal cost { get; set; }
        @AuraEnabled public Decimal costSaved { get; set; }
        @AuraEnabled public Decimal revenueInfluenced { get; set; }
        @AuraEnabled public Decimal roiValue { get; set; }
        @AuraEnabled public Datetime lastDeployedAt { get; set; }

        public AgentSummary(Agent_Registry__c agent) {
            id = agent.Id;
            name = agent.Name;
            status = agent.Status__c;
            agentType = agent.Agent_Type__c;
            agentApiName = agent.Agent_API_Name__c;
            agentforceAgentId = agent.Agentforce_Agent_Id__c;
            businessPurpose = agent.Business_Purpose__c;
            capabilities = agent.Capabilities__c;
            usageInstructions = agent.Usage_Instructions__c;
            hasAgentforceLink = !String.isBlank(agent.Agentforce_Agent_Id__c);
            availability = getAvailability(agent.Status__c, hasAgentforceLink);
            lastDeployedAt = agent.Last_Deployed_At__c;
            runCount = 0;
            successCount = 0;
            escalationCount = 0;
            cost = 0;
            costSaved = 0;
            revenueInfluenced = 0;
        }
    }

    public class RequestSummary {
        @AuraEnabled public Id id { get; set; }
        @AuraEnabled public String requestNumber { get; set; }
        @AuraEnabled public String useCaseName { get; set; }
        @AuraEnabled public String category { get; set; }
        @AuraEnabled public String status { get; set; }
        @AuraEnabled public String templateName { get; set; }
        @AuraEnabled public String agentName { get; set; }
        @AuraEnabled public String requestedByName { get; set; }
        @AuraEnabled public String approverName { get; set; }
        @AuraEnabled public Datetime submittedAt { get; set; }

        public RequestSummary(Agent_Deployment_Request__c request) {
            id = request.Id;
            requestNumber = request.Name;
            useCaseName = String.isBlank(request.Use_Case_Name__c) ? request.Name : request.Use_Case_Name__c;
            category = request.Category__c;
            status = request.Status__c;
            templateName = request.Template__r == null ? null : request.Template__r.Name;
            agentName = request.Agent__r == null ? null : request.Agent__r.Name;
            requestedByName = request.Requested_By__r == null ? null : request.Requested_By__r.Name;
            approverName = request.Approver__r == null ? null : request.Approver__r.Name;
            submittedAt = request.Submitted_At__c;
        }
    }

    private class ReportingWindow {
        Date startDate;
        Date endDate;
    }

    @AuraEnabled(cacheable=true)
    public static DashboardData getDashboardData(Date startDate, Date endDate) {
        ReportingWindow defaultWindow = getRollingWeekEndingToday();

        DashboardData data = new DashboardData();
        data.periodStart = startDate == null ? defaultWindow.startDate : startDate;
        data.periodEnd = endDate == null ? defaultWindow.endDate : endDate;

        if (data.periodEnd < data.periodStart) {
            Date originalStart = data.periodStart;
            data.periodStart = data.periodEnd;
            data.periodEnd = originalStart;
        }

        DateTime startDateTime = DateTime.newInstance(data.periodStart, Time.newInstance(0, 0, 0, 0));
        DateTime endDateTime = DateTime.newInstance(data.periodEnd.addDays(1), Time.newInstance(0, 0, 0, 0));

        List<Agent_Registry__c> agents = [
            SELECT Id, Name, Status__c, Agent_Type__c, Agent_API_Name__c, Agentforce_Agent_Id__c,
                Business_Purpose__c, Capabilities__c, Usage_Instructions__c, Last_Deployed_At__c
            FROM Agent_Registry__c
            WHERE Is_Discoverable__c = TRUE
            ORDER BY LastModifiedDate DESC
            LIMIT 100
        ];

        data.totalAgents = agents.size();
        Map<Id, AgentSummary> summariesByAgentId = new Map<Id, AgentSummary>();
        for (Agent_Registry__c agent : agents) {
            AgentSummary summary = new AgentSummary(agent);
            summariesByAgentId.put(agent.Id, summary);
            data.agents.add(summary);

            if (agent.Status__c == 'Live') {
                data.liveAgents++;
            }
            if (summary.availability == 'Ready to Use') {
                data.readyAgents++;
            }
        }

        if (!summariesByAgentId.isEmpty()) {
            Set<Id> agentIds = summariesByAgentId.keySet();
            for (Agent_Run__c run : [
                SELECT Agent__c, Status__c, Escalated__c, Cost__c, Cost_Saved__c, Revenue_Influenced__c
                FROM Agent_Run__c
                WHERE Agent__c IN :agentIds
                    AND Run_Start__c >= :startDateTime
                    AND Run_Start__c < :endDateTime
            ]) {
                AgentSummary summary = summariesByAgentId.get(run.Agent__c);
                if (summary == null) {
                    continue;
                }

                summary.runCount++;
                data.totalRuns++;

                if (run.Status__c == 'Success') {
                    summary.successCount++;
                    data.successfulRuns++;
                }

                if (run.Escalated__c || run.Status__c == 'Escalated') {
                    summary.escalationCount++;
                    data.escalatedRuns++;
                }

                summary.cost += zeroIfNull(run.Cost__c);
                summary.costSaved += zeroIfNull(run.Cost_Saved__c);
                summary.revenueInfluenced += zeroIfNull(run.Revenue_Influenced__c);
            }
        }

        for (AgentSummary summary : data.agents) {
            summary.roiValue = calculateRoi(summary.costSaved, summary.revenueInfluenced, summary.cost);
            data.totalCost += summary.cost;
            data.totalCostSaved += summary.costSaved;
            data.totalRevenueInfluenced += summary.revenueInfluenced;
        }

        data.aggregateRoiValue = calculateRoi(data.totalCostSaved, data.totalRevenueInfluenced, data.totalCost);
        data.pendingDeploymentRequests = [
            SELECT COUNT()
            FROM Agent_Deployment_Request__c
            WHERE Status__c = 'Submitted'
        ];

        for (Agent_Deployment_Request__c request : [
            SELECT Id, Name, Use_Case_Name__c, Category__c, Status__c, Submitted_At__c,
                Agent__r.Name, Approver__r.Name, Requested_By__r.Name, Template__r.Name
            FROM Agent_Deployment_Request__c
            ORDER BY LastModifiedDate DESC
            LIMIT 10
        ]) {
            data.requests.add(new RequestSummary(request));
        }

        return data;
    }

    private static ReportingWindow getRollingWeekEndingToday() {
        ReportingWindow window = new ReportingWindow();
        window.endDate = Date.today();
        window.startDate = window.endDate.addDays(-6);
        return window;
    }

    private static Decimal zeroIfNull(Decimal value) {
        return value == null ? 0 : value;
    }

    private static Decimal calculateRoi(Decimal costSaved, Decimal revenueInfluenced, Decimal operatingCost) {
        Decimal safeOperatingCost = zeroIfNull(operatingCost);
        if (safeOperatingCost <= 0) {
            return null;
        }

        return ((zeroIfNull(costSaved) + zeroIfNull(revenueInfluenced) - safeOperatingCost) / safeOperatingCost) * 100;
    }

    private static String getAvailability(String status, Boolean hasAgentforceLink) {
        if (status == 'Live' && hasAgentforceLink) {
            return 'Ready to Use';
        }
        if (status == 'Live') {
            return 'Live - Link Needed';
        }
        if (status == 'Approved' || status == 'Deploying') {
            return 'Coming Soon';
        }
        if (status == 'Submitted' || status == 'Pending Approval') {
            return 'Requested';
        }
        if (status == 'Rejected') {
            return 'Not Approved';
        }
        if (status == 'Deployment Failed') {
            return 'Needs Attention';
        }
        if (status == 'Retired') {
            return 'Retired';
        }
        return 'Draft';
    }
}
