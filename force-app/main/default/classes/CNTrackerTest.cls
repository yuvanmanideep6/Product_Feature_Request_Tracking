@IsTest
private class CNTrackerTest {
    @IsTest static void hierarchyAndManualSharing() {
        Id base = [SELECT Id FROM Profile WHERE Name='Minimum Access - Salesforce'].Id;
        Id productRole = [SELECT Id FROM UserRole WHERE DeveloperName='CN_Product'].Id;
        Id juniorRole = [SELECT Id FROM UserRole WHERE DeveloperName='CN_Support'].Id;
        Id permissions = [SELECT Id FROM PermissionSet WHERE Name='CN_Product'].Id;
        List<User> users = new List<User>();
        for (Integer i=0; i<3; i++) {
            users.add(new User(LastName='Reviewer'+i, Alias='rev'+i, ProfileId=base,
                UserRoleId=i==0?productRole:juniorRole,Email='demo@example.invalid',
                Username='reviewer'+i+UserInfo.getOrganizationId()+DateTime.now().getTime()+'@example.invalid',
                TimeZoneSidKey='Asia/Kolkata', LocaleSidKey='en_US',
                EmailEncodingKey='UTF-8',LanguageLocaleKey='en_US'));
        }
        insert users;
        List<PermissionSetAssignment> grants = new List<PermissionSetAssignment>();
        for (User u : users) grants.add(new PermissionSetAssignment(AssigneeId=u.Id,PermissionSetId=permissions));
        insert grants;
        CN_Feature__c item=CNTestData.feature('Reconsider declined export');
        item.Stage__c='Declined';
        item.Public_Update__c='Deferred until the next review';
        System.runAs(users[1]) {
            insert as user item;
        }
        System.runAs(users[0]) {
            CN_Feature__c change=new CN_Feature__c(Id=item.Id,Internal_Notes__c='Review next quarter');
            update as user change;
        }
        System.runAs(users[2]) {
            CN_Feature__c change=new CN_Feature__c(Id=item.Id,Internal_Notes__c='Cannot edit yet');
            System.assert(!Database.update(change,false,AccessLevel.USER_MODE).isSuccess());
        }
        System.runAs(users[1]) {
            insert new CN_Feature__Share(ParentId=item.Id,UserOrGroupId=users[2].Id,
                AccessLevel='Edit',RowCause=Schema.CN_Feature__Share.RowCause.Manual);
        }
        System.runAs(users[2]) {
            CN_Feature__c change=new CN_Feature__c(Id=item.Id,Internal_Notes__c='Reviewed by peer');
            update as user change;
            System.assertEquals('Reviewed by peer',[SELECT Internal_Notes__c FROM CN_Feature__c WHERE Id=:item.Id].Internal_Notes__c);
        }
    }
    @IsTest static void platformIntake() {
        Profile platform = [SELECT Id FROM Profile WHERE Name='Cloudnest Platform' LIMIT 1];
        User support = new User(LastName='Support',Alias='cnagent',ProfileId=platform.Id,
            Email='agent@example.invalid',Username='agent.'+UserInfo.getOrganizationId()+
            DateTime.now().getTime()+'@example.invalid',TimeZoneSidKey='Asia/Kolkata',
            LocaleSidKey='en_US',EmailEncodingKey='UTF-8',LanguageLocaleKey='en_US');
        insert support;
        PermissionSet permissions = [SELECT Id FROM PermissionSet WHERE Name='CN_Support'];
        insert new PermissionSetAssignment(AssigneeId=support.Id,PermissionSetId=permissions.Id);
        User admin = [SELECT Id FROM User WHERE Id=:UserInfo.getUserId()];
        CN_Feature__c f=CNTestData.feature('Incident export');
        Contact customer=new Contact(LastName='Demo');
        System.runAs(admin) {
            insert f;
            Account company=new Account(Name='Demo customer',OwnerId=support.Id);
            insert company;
            customer.AccountId=company.Id;
            customer.OwnerId=support.Id;
            insert customer;
        }
        System.runAs(support) {
            System.assertEquals(1,CNBoard.backlog().size());
            CN_Request__c request=CNTestData.request(f.Id,customer.Id);
            insert as user request;
            System.assertNotEquals(null,request.Id);
            System.assert(!CN_Feature__c.Internal_Notes__c.getDescribe().isAccessible());
            Boolean denied=false;
            try {
                CNBoard.review(f.Id);
            } catch (AuraHandledException ex) {
                denied=true;
            }
            System.assert(denied,'Support cannot move roadmap stages.');
        }
    }
    @IsTest static void rejectionReturnsToTriage() {
        Contact customer=new Contact(LastName='Review');
        insert customer;
        CN_Feature__c item=CNTestData.feature('Bulk downloads');
        item.Stage__c='Review';
        insert item;
        CN_Request__c vote=CNTestData.request(item.Id,customer.Id);
        insert vote;
        Approval.ProcessSubmitRequest proposal=new Approval.ProcessSubmitRequest();
        proposal.setObjectId(item.Id);
        proposal.setNextApproverIds(new Id[]{UserInfo.getUserId()});
        Approval.ProcessResult pending=Approval.process(proposal);
        Approval.ProcessWorkitemRequest decision=new Approval.ProcessWorkitemRequest();
        decision.setWorkitemId(pending.getNewWorkitemIds()[0]);
        decision.setAction('Reject');
        Approval.ProcessResult result=Approval.process(decision);
        System.assertEquals('Rejected',result.getInstanceStatus());
        System.assertEquals('New',[SELECT Stage__c FROM CN_Feature__c WHERE Id=:item.Id].Stage__c);
    }
    @IsTest static void reachAndApi() {
        Account business = new Account(Name='Cloudnest test buyer');
        insert business;
        List<Contact> people = new List<Contact>{
            new Contact(LastName='One',AccountId=business.Id),
            new Contact(LastName='Two',AccountId=business.Id)
        };
        insert people;
        CN_Feature__c item = CNTestData.feature('Regional exports');
        insert item;
        insert new List<CN_Request__c>{
            CNTestData.request(item.Id,people[0].Id), CNTestData.request(item.Id,people[1].Id)
        };
        Test.startTest();
        new CNReach().execute((SchedulableContext)null);
        Test.stopTest();
        CN_Feature__c result = CNPortfolio.demand()[0];
        System.assertEquals(2,result.Demand__c);
        System.assertEquals(1,result.Accounts_Reached__c);
    }
    @IsTest static void pauseForImport() {
        insert new CN_Switch__c(SetupOwnerId=UserInfo.getOrganizationId(),Pause_Notifications__c=true);
        CN_Feature__c f = CNTestData.feature('Import');
        insert f;
        f.Stage__c='Review';
        update f;
        System.assertEquals(0,Limits.getQueueableJobs());
    }
    @IsTest static void roadmapApproval() {
        Contact c = new Contact(LastName='Approvals');
        insert c;
        CN_Feature__c f = CNTestData.feature('Monthly usage limits');
        f.Stage__c = 'Review';
        insert f;
        CN_Request__c vote = CNTestData.request(f.Id,c.Id);
        insert vote;
        Approval.ProcessSubmitRequest proposal = new Approval.ProcessSubmitRequest();
        proposal.setObjectId(f.Id);
        proposal.setProcessDefinitionNameOrId('CN_Roadmap');
        proposal.setNextApproverIds(new Id[]{UserInfo.getUserId()});
        Approval.ProcessResult pending = Approval.process(proposal);
        System.assertEquals('Pending',pending.getInstanceStatus());
        System.assertEquals(1, pending.getNewWorkitemIds().size());
        Approval.ProcessWorkitemRequest decision = new Approval.ProcessWorkitemRequest();
        decision.setWorkitemId(pending.getNewWorkitemIds()[0]);
        decision.setAction('Approve');
        Approval.ProcessResult result = Approval.process(decision);
        System.assertEquals('Approved',result.getInstanceStatus());
        System.assertEquals('Planned',[SELECT Stage__c FROM CN_Feature__c WHERE Id=:f.Id].Stage__c);
        f.Stage__c = 'Building';
        update f;
        f.Stage__c = 'Released';
        System.assert(!Database.update(f,false).isSuccess());
        f.Public_Update__c = 'Now available in Settings.';
        update f;
    }
    @IsTest static void supportRestrictions() {
        Profile basic = [SELECT Id FROM Profile WHERE Name='Minimum Access - Salesforce' LIMIT 1];
        User rep = new User(LastName='Support', Alias='cnrep', ProfileId=basic.Id,
            Email='rep@example.invalid', Username='rep.' + UserInfo.getOrganizationId() +
            DateTime.now().getTime() + '@example.invalid', TimeZoneSidKey='Asia/Kolkata',
            LocaleSidKey='en_US', EmailEncodingKey='UTF-8', LanguageLocaleKey='en_US');
        insert rep;
        PermissionSet access = [SELECT Id FROM PermissionSet WHERE Name='CN_Support' LIMIT 1];
        insert new PermissionSetAssignment(AssigneeId=rep.Id, PermissionSetId=access.Id);
        System.runAs(rep) {
            System.assert(CN_Request__c.SObjectType.getDescribe().isCreateable());
            System.assert(!CN_Feature__c.Internal_Notes__c.getDescribe().isAccessible());
            System.assert(!CN_Feature__c.Stage__c.getDescribe().isUpdateable());
        }
    }
    @IsTest static void decisionText() {
        CN_Feature__c f = CNTestData.feature('Audit log');
        f.Public_Update__c = 'Open Settings for details.';
        f.Internal_Notes__c = 'Private cost estimate';
        f.Stage__c = 'Released';
        CNUpdates.CustomerMessage message = new CNUpdates.DecisionMessage();
        System.assertEquals('Your requested feature is now available. Open Settings for details.', message.body(f));
        f.Stage__c = 'Declined';
        System.assert(!message.body(f).contains(f.Internal_Notes__c));
    }
    @IsTest static void lifecycle() {
        User actor = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
        PermissionSet product = [SELECT Id FROM PermissionSet WHERE Name='CN_Product' LIMIT 1];
        if ([SELECT COUNT() FROM PermissionSetAssignment WHERE AssigneeId=:actor.Id AND PermissionSetId=:product.Id] == 0) {
            insert new PermissionSetAssignment(AssigneeId=actor.Id, PermissionSetId=product.Id);
        }
        System.runAs(actor) {
            Contact person = new Contact(LastName='Tester', Email='test@example.invalid');
            insert person;
            CN_Feature__c item = CNTestData.feature('Scheduled exports');
            insert item;
            CN_Request__c row = CNTestData.request(item.Id, person.Id);
            row.Subscribe__c = true;
            insert row;
            CN_Feature__c top = CNBoard.backlog()[0];
            System.assertEquals(1, top.Demand__c);
            System.assertEquals(2.5, top.Priority__c);
            System.assertNotEquals(null, top.Review_By__c);
            Test.startTest();
            CNBoard.review(item.Id);
            System.assertEquals(1, Limits.getQueueableJobs());
            Test.stopTest();
            System.assertEquals('Review', CNBoard.backlog()[0].Stage__c);
            item = [SELECT Id, Stage__c FROM CN_Feature__c WHERE Id = :item.Id];
            item.Stage__c = 'Released';
            System.assertEquals(false, Database.update(item,false).isSuccess());
            item.Stage__c = 'Planned';
            System.assertEquals(false, Database.update(item,false).isSuccess());
            item.Stage__c = 'Declined';
            item.Public_Update__c = 'Existing reports cover this need.';
            update item;
            System.assertEquals(0, CNBoard.backlog().size());
        }
    }
    @IsTest static void rejectInvalidRequests() {
        Contact c = new Contact(LastName='Opted out', HasOptedOutOfEmail=true);
        insert c;
        CN_Feature__c f = CNTestData.feature('CSV export');
        insert f;
        System.assertEquals(false, Database.insert(CNTestData.feature('csv   EXPORT'),false).isSuccess());
        CN_Request__c row = CNTestData.request(f.Id,c.Id);
        row.Subscribe__c = true;
        System.assertEquals(false,Database.insert(row,false).isSuccess());
        row.Subscribe__c = false;
        try {
            insert new List<CN_Request__c>{CNTestData.request(f.Id,c.Id),CNTestData.request(f.Id,c.Id)};
            System.assert(false, 'Duplicate vote was accepted');
        } catch (DmlException e) {
            System.assert(e.getMessage().contains('Only one request'));
        }
        insert row;
        System.assertEquals(false,Database.insert(CNTestData.request(f.Id,c.Id),false).isSuccess());
    }
    @IsTest static void bulkUpdate() {
        List<CN_Feature__c> items = new List<CN_Feature__c>();
        for (Integer i=0; i<200; i++) items.add(CNTestData.feature('Report '+i));
        insert items;
        for (CN_Feature__c item : items) item.Stage__c = 'Review';
        Test.startTest();
        update items;
        System.assertEquals(1,Limits.getQueueableJobs());
        Test.stopTest();
        System.assertEquals(200,[SELECT COUNT() FROM CN_Feature__c WHERE Stage__c='Review']);
    }
}



