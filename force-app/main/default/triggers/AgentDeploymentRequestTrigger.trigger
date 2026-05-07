trigger AgentDeploymentRequestTrigger on Agent_Deployment_Request__c (before insert, before update, after insert, after update) {
    if (Trigger.isBefore) {
        R4AAgentLifecycleService.beforeDeploymentRequestSave(Trigger.new, Trigger.oldMap);
    }
    if (Trigger.isAfter) {
        R4AAgentLifecycleService.afterDeploymentRequestSave(Trigger.new, Trigger.oldMap);
    }
}
