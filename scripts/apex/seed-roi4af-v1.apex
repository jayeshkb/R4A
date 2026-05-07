Schema.SObjectType roiTemplateType = Schema.getGlobalDescribe().get('Agent_ROI_Template__c');
Schema.SObjectType agentTemplateType = Schema.getGlobalDescribe().get('Agent_Template__c');
Schema.SObjectType taskTemplateType = Schema.getGlobalDescribe().get('Agent_Task_Template__c');
Schema.SObjectType roiVariableType = Schema.getGlobalDescribe().get('Agent_ROI_Variable__c');

Set<String> roiTemplateNames = new Set<String>{ 'Sales Agent ROI', 'Service Agent ROI' };
Map<String, SObject> roiTemplatesByName = new Map<String, SObject>();
for (SObject templateRecord : Database.query('SELECT Id, Name FROM Agent_ROI_Template__c WHERE Name IN :roiTemplateNames')) {
    roiTemplatesByName.put(String.valueOf(templateRecord.get('Name')), templateRecord);
}

List<Map<String, Object>> roiTemplateSpecs = new List<Map<String, Object>>{
    new Map<String, Object>{
        'Name' => 'Sales Agent ROI',
        'Template_Type__c' => 'Sales',
        'Formula_Text__c' => '(Revenue_Influenced + Cost_Saved - Operating_Cost) / Operating_Cost',
        'Description__c' => 'Default Sales agent ROI model.',
        'Is_Default__c' => true,
        'Is_Active__c' => true,
        'Validation_Status__c' => 'Valid',
        'Validation_Message__c' => 'Seeded default formula.',
        'Last_Validated_At__c' => System.now()
    },
    new Map<String, Object>{
        'Name' => 'Service Agent ROI',
        'Template_Type__c' => 'Service',
        'Formula_Text__c' => '((Cases_Deflected * Cost_Per_Case) - Operating_Cost) / Operating_Cost',
        'Description__c' => 'Default Service agent ROI model.',
        'Is_Default__c' => true,
        'Is_Active__c' => true,
        'Validation_Status__c' => 'Valid',
        'Validation_Message__c' => 'Seeded default formula.',
        'Last_Validated_At__c' => System.now()
    }
};

List<SObject> roiTemplatesToInsert = new List<SObject>();
for (Map<String, Object> spec : roiTemplateSpecs) {
    String recordName = String.valueOf(spec.get('Name'));
    if (roiTemplatesByName.containsKey(recordName)) {
        continue;
    }

    SObject record = roiTemplateType.newSObject();
    for (String fieldName : spec.keySet()) {
        record.put(fieldName, spec.get(fieldName));
    }
    roiTemplatesToInsert.add(record);
}
if (!roiTemplatesToInsert.isEmpty()) {
    insert roiTemplatesToInsert;
}

roiTemplatesByName.clear();
for (SObject templateRecord : Database.query('SELECT Id, Name FROM Agent_ROI_Template__c WHERE Name IN :roiTemplateNames')) {
    roiTemplatesByName.put(String.valueOf(templateRecord.get('Name')), templateRecord);
}

Set<String> agentTemplateNames = new Set<String>{ 'Sales Agent Template', 'Service Agent Template' };
Map<String, SObject> agentTemplatesByName = new Map<String, SObject>();
for (SObject templateRecord : Database.query('SELECT Id, Name FROM Agent_Template__c WHERE Name IN :agentTemplateNames')) {
    agentTemplatesByName.put(String.valueOf(templateRecord.get('Name')), templateRecord);
}

List<Map<String, Object>> agentTemplateSpecs = new List<Map<String, Object>>{
    new Map<String, Object>{
        'Name' => 'Sales Agent Template',
        'Template_Type__c' => 'Sales',
        'Description__c' => 'Template for Sales agents that qualify leads, enrich account context, and support meeting handoff.',
        'Is_Active__c' => true,
        'Default_ROI_Template__c' => (Id) roiTemplatesByName.get('Sales Agent ROI').get('Id')
    },
    new Map<String, Object>{
        'Name' => 'Service Agent Template',
        'Template_Type__c' => 'Service',
        'Description__c' => 'Template for Service agents that deflect cases, enrich context, and escalate when needed.',
        'Is_Active__c' => true,
        'Default_ROI_Template__c' => (Id) roiTemplatesByName.get('Service Agent ROI').get('Id')
    }
};

List<SObject> agentTemplatesToInsert = new List<SObject>();
for (Map<String, Object> spec : agentTemplateSpecs) {
    String recordName = String.valueOf(spec.get('Name'));
    if (agentTemplatesByName.containsKey(recordName)) {
        continue;
    }

    SObject record = agentTemplateType.newSObject();
    for (String fieldName : spec.keySet()) {
        record.put(fieldName, spec.get(fieldName));
    }
    agentTemplatesToInsert.add(record);
}
if (!agentTemplatesToInsert.isEmpty()) {
    insert agentTemplatesToInsert;
}

agentTemplatesByName.clear();
for (SObject templateRecord : Database.query('SELECT Id, Name FROM Agent_Template__c WHERE Name IN :agentTemplateNames')) {
    agentTemplatesByName.put(String.valueOf(templateRecord.get('Name')), templateRecord);
}

Set<String> taskNames = new Set<String>{
    'Sales - Enrich Account Context',
    'Sales - Book Meeting',
    'Sales - Require Approval',
    'Service - Deflect Case',
    'Service - Enrich Case Context',
    'Service - Escalate to Human'
};
Set<String> existingTaskNames = new Set<String>();
for (SObject taskRecord : Database.query('SELECT Name FROM Agent_Task_Template__c WHERE Name IN :taskNames')) {
    existingTaskNames.add(String.valueOf(taskRecord.get('Name')));
}

Id salesTemplateId = (Id) agentTemplatesByName.get('Sales Agent Template').get('Id');
Id serviceTemplateId = (Id) agentTemplatesByName.get('Service Agent Template').get('Id');
List<Map<String, Object>> taskTemplateSpecs = new List<Map<String, Object>>{
    new Map<String, Object>{
        'Name' => 'Sales - Enrich Account Context',
        'Agent_Template__c' => salesTemplateId,
        'Action_Type__c' => 'Enrich',
        'Description__c' => 'Collect account, contact, and opportunity context before agent response.',
        'Is_Predefined__c' => true,
        'Requires_Admin_Review__c' => false
    },
    new Map<String, Object>{
        'Name' => 'Sales - Book Meeting',
        'Agent_Template__c' => salesTemplateId,
        'Action_Type__c' => 'Route',
        'Description__c' => 'Route qualified prospects to an owner or scheduling flow.',
        'Is_Predefined__c' => true,
        'Requires_Admin_Review__c' => false
    },
    new Map<String, Object>{
        'Name' => 'Sales - Require Approval',
        'Agent_Template__c' => salesTemplateId,
        'Action_Type__c' => 'Approval',
        'Description__c' => 'Require AgentForce Admin review before sensitive sales action execution.',
        'Is_Predefined__c' => true,
        'Requires_Admin_Review__c' => true
    },
    new Map<String, Object>{
        'Name' => 'Service - Deflect Case',
        'Agent_Template__c' => serviceTemplateId,
        'Action_Type__c' => 'Route',
        'Description__c' => 'Resolve common service requests without opening a human-owned case.',
        'Is_Predefined__c' => true,
        'Requires_Admin_Review__c' => false
    },
    new Map<String, Object>{
        'Name' => 'Service - Enrich Case Context',
        'Agent_Template__c' => serviceTemplateId,
        'Action_Type__c' => 'Enrich',
        'Description__c' => 'Attach customer, entitlement, and case history context for service responses.',
        'Is_Predefined__c' => true,
        'Requires_Admin_Review__c' => false
    },
    new Map<String, Object>{
        'Name' => 'Service - Escalate to Human',
        'Agent_Template__c' => serviceTemplateId,
        'Action_Type__c' => 'Escalate',
        'Description__c' => 'Escalate unresolved or policy-sensitive work to a human owner.',
        'Is_Predefined__c' => true,
        'Requires_Admin_Review__c' => true
    }
};

List<SObject> taskTemplatesToInsert = new List<SObject>();
for (Map<String, Object> spec : taskTemplateSpecs) {
    String recordName = String.valueOf(spec.get('Name'));
    if (existingTaskNames.contains(recordName)) {
        continue;
    }

    SObject record = taskTemplateType.newSObject();
    for (String fieldName : spec.keySet()) {
        record.put(fieldName, spec.get(fieldName));
    }
    taskTemplatesToInsert.add(record);
}
if (!taskTemplatesToInsert.isEmpty()) {
    insert taskTemplatesToInsert;
}

Id salesRoiId = (Id) roiTemplatesByName.get('Sales Agent ROI').get('Id');
Id serviceRoiId = (Id) roiTemplatesByName.get('Service Agent ROI').get('Id');
Set<Id> roiTemplateIds = new Set<Id>{ salesRoiId, serviceRoiId };
Set<String> existingVariableKeys = new Set<String>();
for (SObject variableRecord : Database.query('SELECT Agent_ROI_Template__c, Variable_Name__c FROM Agent_ROI_Variable__c WHERE Agent_ROI_Template__c IN :roiTemplateIds')) {
    existingVariableKeys.add(String.valueOf(variableRecord.get('Agent_ROI_Template__c')) + ':' + String.valueOf(variableRecord.get('Variable_Name__c')));
}

List<Map<String, Object>> variableSpecs = new List<Map<String, Object>>();
Map<String, String> salesVariables = new Map<String, String>{
    'Revenue_Influenced' => 'Agent_Run__c.Revenue_Influenced__c',
    'Cost_Saved' => 'Agent_Run__c.Cost_Saved__c',
    'Operating_Cost' => 'Agent_Run__c.Cost__c',
    'Opportunities_Assisted' => 'Agent_Run_Metric__c.Metric_Value__c',
    'Meetings_Booked' => 'Agent_Run_Metric__c.Metric_Value__c',
    'Time_Saved_Minutes' => 'Agent_Run_Metric__c.Metric_Value__c'
};
for (String variableName : salesVariables.keySet()) {
    List<String> sourceParts = salesVariables.get(variableName).split('\\.');
    variableSpecs.add(new Map<String, Object>{
        'Name' => variableName,
        'Agent_ROI_Template__c' => salesRoiId,
        'Variable_Name__c' => variableName,
        'Source_Object__c' => sourceParts[0],
        'Source_Field__c' => sourceParts[1],
        'Aggregation__c' => 'Sum',
        'Description__c' => 'Seeded Sales ROI variable.'
    });
}

Map<String, String> serviceVariables = new Map<String, String>{
    'Cases_Deflected' => 'Agent_Run_Metric__c.Metric_Value__c',
    'Average_Handle_Time_Saved' => 'Agent_Run_Metric__c.Metric_Value__c',
    'Cost_Per_Case' => 'Agent_Run_Metric__c.Metric_Value__c',
    'CSAT_Impact' => 'Agent_Run_Metric__c.Metric_Value__c',
    'Operating_Cost' => 'Agent_Run__c.Cost__c'
};
for (String variableName : serviceVariables.keySet()) {
    List<String> sourceParts = serviceVariables.get(variableName).split('\\.');
    variableSpecs.add(new Map<String, Object>{
        'Name' => variableName,
        'Agent_ROI_Template__c' => serviceRoiId,
        'Variable_Name__c' => variableName,
        'Source_Object__c' => sourceParts[0],
        'Source_Field__c' => sourceParts[1],
        'Aggregation__c' => 'Sum',
        'Description__c' => 'Seeded Service ROI variable.'
    });
}

List<SObject> variablesToInsert = new List<SObject>();
for (Map<String, Object> spec : variableSpecs) {
    String key = String.valueOf(spec.get('Agent_ROI_Template__c')) + ':' + String.valueOf(spec.get('Variable_Name__c'));
    if (existingVariableKeys.contains(key)) {
        continue;
    }

    SObject record = roiVariableType.newSObject();
    for (String fieldName : spec.keySet()) {
        record.put(fieldName, spec.get(fieldName));
    }
    variablesToInsert.add(record);
}
if (!variablesToInsert.isEmpty()) {
    insert variablesToInsert;
}

System.debug('ROI-4-AgentForce seed complete. Inserted ROI templates=' + roiTemplatesToInsert.size()
    + ', agent templates=' + agentTemplatesToInsert.size()
    + ', task templates=' + taskTemplatesToInsert.size()
    + ', variables=' + variablesToInsert.size());
