public without sharing class CNUpdates implements Queueable {
    public interface CustomerMessage {
        String body(CN_Feature__c feature);
    }

    public abstract class StatusMessage implements CustomerMessage {
        public String body(CN_Feature__c feature) {
            String note = feature.Public_Update__c;
            return headline(feature.Stage__c) + (String.isBlank(note) ? '' : ' ' + note);
        }
        protected abstract String headline(String stage);
    }

    public class ProgressMessage extends StatusMessage {
        protected override String headline(String stage) {
            return 'Your request is now in the ' + stage + ' stage.';
        }
    }

    public class DecisionMessage extends StatusMessage {
        protected override String headline(String stage) {
            return stage == 'Released' ? 'Your requested feature is now available.' :
                'We have decided against this change for now.';
        }
    }

    private Map<Id,String> stages;
    private Id lastId;

    public CNUpdates(Map<Id,String> changes, Id cursor) {
        stages = changes;
        lastId = cursor;
    }

    public void execute(QueueableContext context) {
        if (lastId == null) lastId = (Id)(CN_Request__c.SObjectType.getDescribe().getKeyPrefix() + '000000000000');
        Set<Id> features = stages.keySet();
        List<CN_Request__c> rows = [
            SELECT Requester__c, Feature__c, Feature__r.Name, Feature__r.Stage__c,
                   Feature__r.Public_Update__c
            FROM CN_Request__c
            WHERE Feature__c IN :features AND Subscribe__c = true
              AND Requester__r.CN_Inactive__c = false AND Requester__r.HasOptedOutOfEmail = false AND Requester__r.Email != null
              AND Id > :lastId
            ORDER BY Id LIMIT 11
        ];
        List<Messaging.SingleEmailMessage> mail = new List<Messaging.SingleEmailMessage>();
        for (Integer i = 0; i < Math.min(10, rows.size()); i++) {
            CN_Request__c row = rows[i];
            CN_Feature__c feature = row.Feature__r;
            if (feature.Stage__c != stages.get(row.Feature__c)) continue;
            Messaging.SingleEmailMessage message = new Messaging.SingleEmailMessage();
            message.setTargetObjectId(row.Requester__c);
            message.setOptOutPolicy('FILTER');
            message.setSaveAsActivity(false);
            message.setSubject('Cloudnest | ' + feature.Name);
            CustomerMessage template = new ProgressMessage();
            if (feature.Stage__c == 'Released' || feature.Stage__c == 'Declined') {
                template = new DecisionMessage();
            }
            message.setPlainTextBody(template.body(feature));
            mail.add(message);
        }
        if (!mail.isEmpty()) Messaging.sendEmail(mail);
        if (rows.size() > 10) System.enqueueJob(new CNUpdates(stages, rows[9].Id));
    }
}
