public without sharing class CNReach implements Database.Batchable<SObject>, Schedulable {
    public void execute(SchedulableContext context) {
        Integer size = CN_Config__mdt.getInstance('Default').Batch_Size__c.intValue();
        Database.executeBatch(new CNReach(), Math.max(1, Math.min(200, size)));
    }

    public Database.QueryLocator start(Database.BatchableContext context) {
        return Database.getQueryLocator([
            SELECT Id, Accounts_Reached__c FROM CN_Feature__c
            WHERE Demand__c > 0 OR Accounts_Reached__c > 0
        ]);
    }

    public void execute(Database.BatchableContext context, List<CN_Feature__c> scope) {
        Map<Id,Integer> totals = new Map<Id,Integer>();
        for (AggregateResult row : [
            SELECT Feature__c, COUNT_DISTINCT(Requester__r.AccountId) companies
            FROM CN_Request__c WHERE Feature__c IN :scope GROUP BY Feature__c
        ]) {
            totals.put((Id)row.get('Feature__c'), (Integer)row.get('companies'));
        }
        List<CN_Feature__c> changes = new List<CN_Feature__c>();
        for (CN_Feature__c feature : scope) {
            Integer count = totals.containsKey(feature.Id) ? totals.get(feature.Id) : 0;
            if (count != feature.Accounts_Reached__c) {
                changes.add(new CN_Feature__c(Id=feature.Id, Accounts_Reached__c=count));
            }
        }
        if (changes.isEmpty()) return;
        update changes;
        List<CN_Reach__e> events = new List<CN_Reach__e>();
        for (CN_Feature__c item : changes) {
            events.add(new CN_Reach__e(Feature_Id__c=item.Id, Accounts__c=item.Accounts_Reached__c));
        }
        EventBus.publish(events);
    }

    public void finish(Database.BatchableContext context) {
        System.debug('Cloudnest account reach refresh complete.');
    }
}
