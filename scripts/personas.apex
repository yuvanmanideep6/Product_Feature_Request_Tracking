// Demo users have no deliverable mailbox. Use administrator Login As for UAT.
Id platformProfile = [SELECT Id FROM Profile WHERE Name='Cloudnest Platform' LIMIT 1].Id;
Id baseProfile = [SELECT Id FROM Profile WHERE Name='Minimum Access - Salesforce' LIMIT 1].Id;
Map<String,Id> roles = new Map<String,Id>();
for (UserRole role : [SELECT Id, DeveloperName FROM UserRole WHERE DeveloperName IN ('CN_Product','CN_Support')]) {
    roles.put(role.DeveloperName,role.Id);
}
List<User> actors = new List<User>();
for (String persona : new List<String>{'Lead','Support','Observer'}) {
    String login = 'cn.' + persona + '.' + UserInfo.getOrganizationId() + '@example.invalid';
    List<User> found = [SELECT Id FROM User WHERE Username=:login];
    if (!found.isEmpty()) {
        actors.add(found[0]);
        continue;
    }
    User actor = new User(FirstName='Cloudnest',LastName=persona,Username=login,
        Email=login, Alias='cn'+persona.left(6),TimeZoneSidKey='Asia/Kolkata',
        LanguageLocaleKey='en_US',LocaleSidKey='en_US',EmailEncodingKey='UTF-8',
        ProfileId=persona=='Lead'?baseProfile:platformProfile,
        UserRoleId=roles.get(persona=='Lead'?'CN_Product':'CN_Support'));
    Database.DMLOptions options = new Database.DMLOptions();
    options.emailHeader.triggerUserEmail=false;
    actor.setOptions(options);
    insert actor;
    actors.add(actor);
}
Id team = [SELECT Id FROM PermissionSetGroup WHERE DeveloperName='CN_Product_Team' AND Status='Updated'].Id;
Id support = [SELECT Id FROM PermissionSet WHERE Name='CN_Support'].Id;
Id lead = actors[0].Id;
Id rep = actors[1].Id;
if ([SELECT COUNT() FROM PermissionSetAssignment WHERE AssigneeId=:lead AND PermissionSetGroupId=:team]==0) {
    insert new PermissionSetAssignment(AssigneeId=lead,PermissionSetGroupId=team);
}
if ([SELECT COUNT() FROM PermissionSetAssignment WHERE AssigneeId=:rep AND PermissionSetId=:support]==0) {
    insert new PermissionSetAssignment(AssigneeId=rep,PermissionSetId=support);
}
Id leads = [SELECT Id FROM Group WHERE DeveloperName='CN_Leads' AND Type='Regular'].Id;
for (Id member : new Set<Id>{lead,UserInfo.getUserId()}) {
    if ([SELECT COUNT() FROM GroupMember WHERE GroupId=:leads AND UserOrGroupId=:member]==0) {
        insert new GroupMember(GroupId=leads,UserOrGroupId=member);
    }
}
