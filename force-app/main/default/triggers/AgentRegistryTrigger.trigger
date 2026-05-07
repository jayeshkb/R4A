trigger AgentRegistryTrigger on Agent_Registry__c (before insert, before update) {
    R4AAgentLifecycleService.beforeAgentRegistrySave(Trigger.new);
}
