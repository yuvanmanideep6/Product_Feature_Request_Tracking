@IsTest
public class CNTestData {
    public static CN_Feature__c feature(String title) {
        return new CN_Feature__c(Name=title, Area__c='Reporting', Stage__c='New', Effort__c=2);
    }
    public static CN_Request__c request(Id feature, Id person) {
        return new CN_Request__c(Feature__c=feature, Requester__c=person,
            Business_Need__c='Avoid manual month-end export', Impact__c='Blocker');
    }
}
