trigger CNFeatures on CN_Feature__c (before insert, before update, after update) {
    if (Trigger.isBefore) {
        CNTracker.prepare(Trigger.new);
    } else {
        CNTracker.notifyChanges(Trigger.new, Trigger.oldMap);
    }
}
