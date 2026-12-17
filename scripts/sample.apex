// Create only fictional contacts. Reuse existing demo records on subsequent runs.
List<String> titles = new List<String>{
    'Scheduled PDF exports', 'SAML single sign-on', 'Slack release alerts',
    'Shared workspace templates', 'Audit log downloads', 'Weekly team digest'
};
List<String> areas = new List<String>{'Reporting','Security','Integrations','Workspace','Security','Workspace'};
List<String> needs = new List<String>{
    'Finance needs a monthly board pack without rebuilding reports.',
    'IT cannot onboard the rest of the team until central login is available.',
    'Support misses releases while switching between tools.',
    'New branches repeat the same setup for each client.',
    'Compliance needs a searchable record of permission changes.',
    'Managers spend Monday mornings requesting individual updates.'
};
List<String> names = new List<String>{'Rao','Kumar','Shah','Patel'};
List<Contact> people = new List<Contact>();
Map<String,Contact> known = new Map<String,Contact>();
for (Contact c : [SELECT Email FROM Contact WHERE Email LIKE 'cn-demo-%@example.invalid']) {
    known.put(c.Email, c);
}
for (Integer i=0; i<names.size(); i++) {
    String address = 'cn-demo-'+i+'@example.invalid';
    people.add(known.containsKey(address) ? known.get(address) :
        new Contact(LastName=names[i],FirstName='Demo',Email=address));
}
upsert people;
List<CN_Feature__c> features = new List<CN_Feature__c>();
for (Integer i=0; i<titles.size(); i++) {
    features.add(new CN_Feature__c(Name=titles[i], Area__c=areas[i],
        Match_Key__c=areas[i]+':'+titles[i].toLowerCase(), Effort__c=Math.mod(i+1,5)+1));
}
Database.UpsertResult[] saved = Database.upsert(features, CN_Feature__c.Match_Key__c, true);
List<String> stages = new List<String>{'Review','Review','New','New','Review','Review'};
List<CN_Feature__c> updates = new List<CN_Feature__c>();
for (Integer i=0; i<features.size(); i++) {
    if (saved[i].isCreated() && stages[i] != 'New') {
        updates.add(new CN_Feature__c(Id=features[i].Id, Stage__c=stages[i]));
    }
}
update updates;
List<CN_Request__c> feedback = new List<CN_Request__c>();
for (Integer i=0; i<features.size(); i++) {
    for (Integer j=0; j<=Math.mod(i+2,4); j++) {
        feedback.add(new CN_Request__c(Feature__c=features[i].Id, Requester__c=people[j].Id,
            Match_Key__c=String.valueOf(features[i].Id)+':'+people[j].Id,
            Impact__c=i==1 || i==4 ? 'Blocker' : (j==0 ? 'Productivity' : 'Convenience'),
            Business_Need__c=needs[i], Subscribe__c=false));
    }
}
upsert feedback CN_Request__c.Match_Key__c;
System.debug([SELECT Feature__c, COUNT(Id) FROM CN_Request__c WHERE Feature__c IN :features GROUP BY Feature__c]);


