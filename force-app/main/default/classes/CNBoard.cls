public with sharing class CNBoard {
    @AuraEnabled(cacheable=true)
    public static List<CN_Feature__c> backlog() {
        return [SELECT Accounts_Reached__c, Name, Area__c, Stage__c, Demand__c, Priority__c, Review_By__c
                FROM CN_Feature__c WHERE Stage__c NOT IN ('Released','Declined')
                WITH USER_MODE ORDER BY Priority__c DESC, CreatedDate ASC LIMIT 200];
    }

    @AuraEnabled
    public static void review(Id featureId) {
        if (!CN_Feature__c.SObjectType.getDescribe().isUpdateable() ||
            !CN_Feature__c.Stage__c.getDescribe().isUpdateable() ||
            !FeatureManagement.checkPermission('CN_Review')) {
            throw new AuraHandledException('Only product reviewers can change the stage.');
        }
        CN_Feature__c item = [SELECT Stage__c FROM CN_Feature__c
                              WHERE Id = :featureId WITH USER_MODE FOR UPDATE];
        if (item.Stage__c != 'New') throw new AuraHandledException('Already reviewed. Refresh the board.');
        item.Stage__c = 'Review';
        update as user item;
    }
}
