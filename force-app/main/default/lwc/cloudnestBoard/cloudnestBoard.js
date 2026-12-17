import { LightningElement, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import backlog from '@salesforce/apex/CNBoard.backlog';
import review from '@salesforce/apex/CNBoard.review';
import canEdit from '@salesforce/customPermission/CN_Review';

export default class CloudnestBoard extends LightningElement {
    rows = [];
    busy = true;
    error;
    result;
    @wire(backlog)
    load(result) {
        this.result = result;
        const { data, error } = result;
        if (data || error) this.busy = false;
        this.error = error?.body?.message;
        this.rows = (data || []).map(item => ({
            ...item, link: '/' + item.Id, fresh: item.Stage__c === 'New' && !!canEdit
        }));
    }
    get empty() { return !this.busy && !this.error && !this.rows.length; }
    async handleClick(event) {
        const featureId = event.currentTarget.dataset.id;
        this.busy = true;
        this.error = undefined;
        try {
            if (featureId) await review({ featureId });
            await refreshApex(this.result);
            if (featureId) this.dispatchEvent(new ShowToastEvent({
                title: 'Feature moved to review', variant: 'success'
            }));
        } catch (e) {
            this.error = e.body?.message || 'Unable to update. Check edit access.';
        } finally { this.busy = false; }
    }
}
