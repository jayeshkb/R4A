public without sharing class R4AAgentLifecycleService {
    private static final String AGENT_STATUS_DRAFT = 'Draft';
    private static final String AGENT_STATUS_SUBMITTED = 'Submitted';
    private static final String AGENT_STATUS_APPROVED = 'Approved';
    private static final String AGENT_STATUS_REJECTED = 'Rejected';
    private static final String AGENT_STATUS_DEPLOYING = 'Deploying';
    private static final String AGENT_STATUS_LIVE = 'Live';
    private static final String AGENT_STATUS_FAILED = 'Deployment Failed';

    private static final String REQUEST_STATUS_DRAFT = 'Draft';
    private static final String REQUEST_STATUS_SUBMITTED = 'Submitted';
    private static final String REQUEST_STATUS_APPROVED = 'Approved';
    private static final String REQUEST_STATUS_REJECTED = 'Rejected';
    private static final String REQUEST_STATUS_DEPLOYING = 'Deploying';
    private static final String REQUEST_STATUS_LIVE = 'Live';
    private static final String REQUEST_STATUS_FAILED = 'Failed';

    public static void beforeAgentRegistrySave(List<Agent_Registry__c> records) {
        Map<String, Id> defaultTemplateIdsByType = getDefaultRoiTemplateIdsByType(records);

        for (Agent_Registry__c agent : records) {
            if (String.isBlank(agent.Status__c)) {
                agent.Status__c = AGENT_STATUS_DRAFT;
            }
            if (agent.Business_Owner__c == null) {
                agent.Business_Owner__c = UserInfo.getUserId();
            }
            if (String.isBlank(agent.Agent_API_Name__c)) {
                agent.Agent_API_Name__c = toApiName(agent.Name);
            }
            if (String.isBlank(agent.Current_Version__c)) {
                agent.Current_Version__c = '0.1';
            }
            if (agent.Is_Discoverable__c == null) {
                agent.Is_Discoverable__c = true;
            }
            if (agent.ROI_Template__c == null && !String.isBlank(agent.Agent_Type__c)) {
                agent.ROI_Template__c = defaultTemplateIdsByType.get(agent.Agent_Type__c);
            }
        }
    }

    public static void beforeDeploymentRequestSave(
        List<Agent_Deployment_Request__c> records,
        Map<Id, Agent_Deployment_Request__c> oldMap
    ) {
        Datetime nowValue = System.now();
        Boolean isInsert = oldMap == null;

        for (Agent_Deployment_Request__c request : records) {
            if (request.Requested_By__c == null) {
                request.Requested_By__c = UserInfo.getUserId();
            }
            if (String.isBlank(request.Category__c)) {
                request.Category__c = 'Sales';
            }
        }

        Map<String, Id> defaultAgentTemplateIdsByType = getDefaultAgentTemplateIdsByType(records);

        for (Agent_Deployment_Request__c request : records) {
            if (request.Template__c == null && !String.isBlank(request.Category__c)) {
                request.Template__c = defaultAgentTemplateIdsByType.get(request.Category__c);
            }
            if (isInsert && (String.isBlank(request.Status__c) || request.Status__c == REQUEST_STATUS_DRAFT)) {
                request.Status__c = REQUEST_STATUS_SUBMITTED;
            } else if (String.isBlank(request.Status__c)) {
                request.Status__c = REQUEST_STATUS_DRAFT;
            }
            if (String.isBlank(request.Deployment_Mode__c)) {
                request.Deployment_Mode__c = 'Manual';
            }
            if (isInsert && request.Agent__c == null && String.isBlank(request.Use_Case_Name__c)) {
                request.Use_Case_Name__c.addError('Enter a use case name so ROI-4-AgentForce can create the agent registry record.');
            }
        }

        attachNewAgentRecords(records, isInsert);

        for (Agent_Deployment_Request__c request : records) {
            if (!isNewOrChangedStatus(request, oldMap)) {
                continue;
            }

            if (request.Status__c == REQUEST_STATUS_SUBMITTED && request.Submitted_At__c == null) {
                request.Submitted_At__c = nowValue;
            }
            if (isApprovedOrLater(request.Status__c)) {
                if (request.Approver__c == null) {
                    request.Approver__c = UserInfo.getUserId();
                }
                if (request.Approved_At__c == null) {
                    request.Approved_At__c = nowValue;
                }
            }
            if (request.Status__c == REQUEST_STATUS_LIVE && request.Deployed_At__c == null) {
                request.Deployed_At__c = nowValue;
            }
        }
    }

    public static void afterDeploymentRequestSave(
        List<Agent_Deployment_Request__c> records,
        Map<Id, Agent_Deployment_Request__c> oldMap
    ) {
        Map<Id, Agent_Deployment_Request__c> requestsByAgentId = new Map<Id, Agent_Deployment_Request__c>();

        for (Agent_Deployment_Request__c request : records) {
            if (request.Agent__c == null || !isNewOrChangedStatus(request, oldMap)) {
                continue;
            }

            String agentStatus = toAgentStatus(request.Status__c);
            if (agentStatus != null) {
                requestsByAgentId.put(request.Agent__c, request);
            }
        }

        if (requestsByAgentId.isEmpty()) {
            return;
        }

        List<Agent_Registry__c> agentsToUpdate = new List<Agent_Registry__c>();
        for (Agent_Deployment_Request__c request : requestsByAgentId.values()) {
            Agent_Registry__c agent = new Agent_Registry__c(
                Id = request.Agent__c,
                Status__c = toAgentStatus(request.Status__c)
            );

            if (request.Approver__c != null && isApprovedOrLater(request.Status__c)) {
                agent.AgentForce_Admin__c = request.Approver__c;
            }
            if (request.Status__c == REQUEST_STATUS_LIVE) {
                agent.Last_Deployed_At__c = request.Deployed_At__c == null ? System.now() : request.Deployed_At__c;
                agent.Current_Version__c = '1.0';
            }

            agentsToUpdate.add(agent);
        }

        update agentsToUpdate;
    }

    private static Boolean isNewOrChangedStatus(
        Agent_Deployment_Request__c request,
        Map<Id, Agent_Deployment_Request__c> oldMap
    ) {
        return oldMap == null || oldMap.get(request.Id).Status__c != request.Status__c;
    }

    private static Boolean isApprovedOrLater(String requestStatus) {
        return requestStatus == REQUEST_STATUS_APPROVED
            || requestStatus == REQUEST_STATUS_DEPLOYING
            || requestStatus == REQUEST_STATUS_LIVE;
    }

    private static void attachNewAgentRecords(List<Agent_Deployment_Request__c> records, Boolean isInsert) {
        if (!isInsert) {
            return;
        }

        List<Agent_Deployment_Request__c> requestsNeedingAgent = new List<Agent_Deployment_Request__c>();
        List<Agent_Registry__c> agentsToInsert = new List<Agent_Registry__c>();
        for (Agent_Deployment_Request__c request : records) {
            if (request.Agent__c != null || String.isBlank(request.Use_Case_Name__c)) {
                continue;
            }

            requestsNeedingAgent.add(request);
            agentsToInsert.add(new Agent_Registry__c(
                Name = request.Use_Case_Name__c,
                Agent_Type__c = String.isBlank(request.Category__c) ? 'Sales' : request.Category__c,
                Business_Owner__c = request.Requested_By__c,
                Business_Purpose__c = request.Use_Case_Description__c,
                Capabilities__c = request.Requested_Actions__c,
                Usage_Instructions__c = 'This requested agent is not live yet. Track the linked deployment request for approval and availability.',
                Is_Discoverable__c = true
            ));
        }

        if (agentsToInsert.isEmpty()) {
            return;
        }

        insert agentsToInsert;
        for (Integer i = 0; i < requestsNeedingAgent.size(); i++) {
            requestsNeedingAgent[i].Agent__c = agentsToInsert[i].Id;
        }
    }

    private static String toAgentStatus(String requestStatus) {
        if (requestStatus == REQUEST_STATUS_SUBMITTED) {
            return AGENT_STATUS_SUBMITTED;
        }
        if (requestStatus == REQUEST_STATUS_APPROVED) {
            return AGENT_STATUS_APPROVED;
        }
        if (requestStatus == REQUEST_STATUS_REJECTED) {
            return AGENT_STATUS_REJECTED;
        }
        if (requestStatus == REQUEST_STATUS_DEPLOYING) {
            return AGENT_STATUS_DEPLOYING;
        }
        if (requestStatus == REQUEST_STATUS_LIVE) {
            return AGENT_STATUS_LIVE;
        }
        if (requestStatus == REQUEST_STATUS_FAILED) {
            return AGENT_STATUS_FAILED;
        }
        return null;
    }

    private static Map<String, Id> getDefaultRoiTemplateIdsByType(List<Agent_Registry__c> records) {
        Set<String> templateTypes = new Set<String>();
        for (Agent_Registry__c agent : records) {
            if (agent.ROI_Template__c == null && !String.isBlank(agent.Agent_Type__c)) {
                templateTypes.add(agent.Agent_Type__c);
            }
        }

        Map<String, Id> templateIdsByType = new Map<String, Id>();
        if (templateTypes.isEmpty()) {
            return templateIdsByType;
        }

        for (Agent_ROI_Template__c template : [
            SELECT Id, Template_Type__c
            FROM Agent_ROI_Template__c
            WHERE Is_Active__c = TRUE
                AND Is_Default__c = TRUE
                AND Template_Type__c IN :templateTypes
            ORDER BY CreatedDate ASC
        ]) {
            if (!templateIdsByType.containsKey(template.Template_Type__c)) {
                templateIdsByType.put(template.Template_Type__c, template.Id);
            }
        }

        return templateIdsByType;
    }

    private static Map<String, Id> getDefaultAgentTemplateIdsByType(List<Agent_Deployment_Request__c> records) {
        Set<String> templateTypes = new Set<String>();
        for (Agent_Deployment_Request__c request : records) {
            if (request.Template__c == null && !String.isBlank(request.Category__c)) {
                templateTypes.add(request.Category__c);
            }
        }

        Map<String, Id> templateIdsByType = new Map<String, Id>();
        if (templateTypes.isEmpty()) {
            return templateIdsByType;
        }

        for (Agent_Template__c template : [
            SELECT Id, Template_Type__c
            FROM Agent_Template__c
            WHERE Is_Active__c = TRUE
                AND Template_Type__c IN :templateTypes
            ORDER BY CreatedDate ASC
        ]) {
            if (!templateIdsByType.containsKey(template.Template_Type__c)) {
                templateIdsByType.put(template.Template_Type__c, template.Id);
            }
        }

        return templateIdsByType;
    }

    @TestVisible
    private static String toApiName(String displayName) {
        if (String.isBlank(displayName)) {
            return 'Agent';
        }

        String apiName = displayName.trim()
            .replaceAll('[^A-Za-z0-9]+', '_')
            .replaceAll('_+', '_')
            .replaceAll('^_+', '')
            .replaceAll('_+$', '');

        if (String.isBlank(apiName)) {
            apiName = 'Agent';
        }
        if (!Pattern.compile('^[A-Za-z]').matcher(apiName).find()) {
            apiName = 'Agent_' + apiName;
        }
        if (apiName.length() > 120) {
            apiName = apiName.substring(0, 120).replaceAll('_+$', '');
        }

        return apiName;
    }
}
