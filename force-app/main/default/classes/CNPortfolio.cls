@RestResource(urlMapping='/cloudnest/v1/demand')
global with sharing class CNPortfolio {
    @HttpGet
    global static List<CN_Feature__c> demand() {
        // Return only roadmap fields the authenticated user can read.
        return [SELECT Id, Name, Stage__c, Demand__c, Accounts_Reached__c, Priority__c
                FROM CN_Feature__c WHERE Demand__c > 0
                WITH USER_MODE ORDER BY Priority__c DESC, Id LIMIT 200];
    }
}
