// Attach only the project's fictional contacts to synthetic customer accounts.
List<Contact> contacts = [SELECT Id, AccountId, Email FROM Contact
    WHERE Email IN ('cn-demo-0@example.invalid','cn-demo-1@example.invalid',
        'cn-demo-2@example.invalid','cn-demo-3@example.invalid') ORDER BY Email];
System.assertEquals(4,contacts.size());
List<String> customers = new List<String>{'CN Demo - Orbit','CN Demo - Helio','CN Demo - Pine'};
Map<String,Account> byName = new Map<String,Account>();
for (Account a : [SELECT Id, Name FROM Account WHERE Name IN :customers]) byName.put(a.Name,a);
for (String company : customers) {
    if (byName.containsKey(company)) continue;
    Account a = new Account(Name=company);
    insert a;
    byName.put(company,a);
}
for (Integer i=0;i<contacts.size();i++) {
    if (contacts[i].AccountId==null) contacts[i].AccountId=byName.get(customers[Math.mod(i,3)]).Id;
}
update contacts;
if ([SELECT COUNT() FROM CronTrigger WHERE CronJobDetail.Name='Cloudnest nightly company count' AND State='WAITING']==0) {
    System.schedule('Cloudnest nightly company count','0 0 2 * * ?',new CNReach());
}
new CNReach().execute((SchedulableContext)null);
