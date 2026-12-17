public without sharing class CNTracker {
    public static void prepare(List<CN_Feature__c> features) {
        for (CN_Feature__c item : features) {
            if (Trigger.isUpdate && item.Stage__c != ((CN_Feature__c)Trigger.oldMap.get(item.Id)).Stage__c) {
                item.Escalated__c = false;
            }
            item.Match_Key__c = item.Area__c + ':' + String.valueOf(item.Name).normalizeSpace().toLowerCase();
        }
    }

    public static void checkRequests(List<CN_Request__c> requests) {
        Set<Id> contactIds = new Set<Id>();
        for (CN_Request__c row : requests) {
            if (row.Subscribe__c) contactIds.add(row.Requester__c);
        }
        Map<Id, Contact> contacts = new Map<Id, Contact>([
            SELECT Email, HasOptedOutOfEmail FROM Contact WHERE Id IN :contactIds
        ]);
        Set<String> seen = new Set<String>();
        for (CN_Request__c row : requests) {
            row.Match_Key__c = String.valueOf(row.Feature__c) + ':' + row.Requester__c;
            if (!seen.add(row.Match_Key__c)) {
                row.addError('Only one request per contact and feature is allowed.');
            }
            Contact person = contacts.get(row.Requester__c);
            if (row.Subscribe__c && (person == null || person.Email == null || person.HasOptedOutOfEmail)) {
                row.addError('Check email and consent or turn off updates.');
            }
        }
    }

    private static Set<String> sent = new Set<String>();

    public static void notifyChanges(List<CN_Feature__c> items, Map<Id,CN_Feature__c> previous) {
        if (CN_Switch__c.getInstance().Pause_Notifications__c == true) return;
        if (!CN_Config__mdt.getInstance('Default').Enabled__c) return;
        Map<Id,String> changes = new Map<Id,String>();
        for (CN_Feature__c item : items) {
            if (item.Stage__c != previous.get(item.Id).Stage__c &&
                sent.add(String.valueOf(item.Id) + ':' + item.Stage__c)) {
                changes.put(item.Id, item.Stage__c);
            }
        }
        if (!changes.isEmpty()) System.enqueueJob(new CNUpdates(changes, null));
    }
}
