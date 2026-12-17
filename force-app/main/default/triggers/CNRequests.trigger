trigger CNRequests on CN_Request__c (before insert, before update) {
    CNTracker.checkRequests(Trigger.new);
}
