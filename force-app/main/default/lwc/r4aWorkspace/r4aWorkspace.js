import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { refreshApex } from '@salesforce/apex';
import getDashboardData from '@salesforce/apex/R4ADashboardController.getDashboardData';

const COLUMNS = [
    {
        label: 'Agent',
        fieldName: 'name',
        type: 'text',
        wrapText: true
    },
    {
        label: 'Purpose',
        fieldName: 'businessPurpose',
        type: 'text',
        wrapText: true
    },
    {
        label: 'Type',
        fieldName: 'agentType',
        type: 'text',
        fixedWidth: 100
    },
    {
        label: 'Availability',
        fieldName: 'availability',
        type: 'text',
        fixedWidth: 150
    },
    {
        label: 'Capabilities',
        fieldName: 'capabilities',
        type: 'text',
        wrapText: true
    },
    {
        label: 'ROI %',
        fieldName: 'roiValue',
        type: 'number',
        fixedWidth: 110,
        typeAttributes: {
            maximumFractionDigits: 1,
            minimumFractionDigits: 1
        }
    },
    {
        type: 'button-icon',
        fixedWidth: 52,
        typeAttributes: {
            iconName: 'utility:preview',
            name: 'view',
            alternativeText: 'Open',
            title: 'Open',
            variant: 'bare'
        }
    }
];

const REQUEST_COLUMNS = [
    {
        label: 'Use Case',
        fieldName: 'useCaseName',
        type: 'text',
        wrapText: true
    },
    {
        label: 'Category',
        fieldName: 'category',
        type: 'text',
        fixedWidth: 110
    },
    {
        label: 'Status',
        fieldName: 'status',
        type: 'text',
        fixedWidth: 140
    },
    {
        label: 'Template',
        fieldName: 'templateName',
        type: 'text',
        wrapText: true
    },
    {
        label: 'Submitted',
        fieldName: 'submittedAt',
        type: 'date',
        fixedWidth: 140,
        typeAttributes: {
            day: '2-digit',
            month: 'short',
            year: 'numeric'
        }
    },
    {
        type: 'button-icon',
        fixedWidth: 52,
        typeAttributes: {
            iconName: 'utility:preview',
            name: 'view',
            alternativeText: 'Open',
            title: 'Open',
            variant: 'bare'
        }
    }
];

function toLocalIsoDate(value) {
    const year = value.getFullYear();
    const month = String(value.getMonth() + 1).padStart(2, '0');
    const day = String(value.getDate()).padStart(2, '0');
    return `${year}-${month}-${day}`;
}

function getDateOffset(offsetDays) {
    const value = new Date();
    value.setDate(value.getDate() + offsetDays);
    return toLocalIsoDate(value);
}

export default class R4aWorkspace extends NavigationMixin(LightningElement) {
    columns = COLUMNS;
    requestColumns = REQUEST_COLUMNS;
    data;
    error;
    startDate = getDateOffset(-6);
    endDate = getDateOffset(0);
    wiredDashboardResult;

    @wire(getDashboardData, { startDate: '$startDate', endDate: '$endDate' })
    wiredDashboard(result) {
        this.wiredDashboardResult = result;
        if (result.data) {
            this.data = result.data;
            this.error = undefined;
            if (!this.startDate) {
                this.startDate = result.data.periodStart;
            }
            if (!this.endDate) {
                this.endDate = result.data.periodEnd;
            }
        } else if (result.error) {
            this.error = result.error;
            this.data = undefined;
        }
    }

    get agents() {
        return this.data ? this.data.agents : [];
    }

    get requests() {
        return this.data ? this.data.requests : [];
    }

    get totalAgents() {
        return this.data ? this.data.totalAgents : 0;
    }

    get liveAgents() {
        return this.data ? this.data.liveAgents : 0;
    }

    get readyAgents() {
        return this.data ? this.data.readyAgents : 0;
    }

    get totalRuns() {
        return this.data ? this.data.totalRuns : 0;
    }

    get successfulRuns() {
        return this.data ? this.data.successfulRuns : 0;
    }

    get escalatedRuns() {
        return this.data ? this.data.escalatedRuns : 0;
    }

    get pendingDeploymentRequests() {
        return this.data ? this.data.pendingDeploymentRequests : 0;
    }

    get totalCost() {
        return this.formatCurrency(this.data ? this.data.totalCost : 0);
    }

    get totalCostSaved() {
        return this.formatCurrency(this.data ? this.data.totalCostSaved : 0);
    }

    get totalRevenueInfluenced() {
        return this.formatCurrency(this.data ? this.data.totalRevenueInfluenced : 0);
    }

    get aggregateRoi() {
        if (!this.data || this.data.aggregateRoiValue === null || this.data.aggregateRoiValue === undefined) {
            return 'N/A';
        }
        return `${Number(this.data.aggregateRoiValue).toFixed(1)}%`;
    }

    get windowLabel() {
        if (!this.data) {
            return 'Loading reporting window';
        }
        return `${this.data.periodStart} through ${this.data.periodEnd}`;
    }

    get errorMessage() {
        if (!this.error) {
            return '';
        }
        if (Array.isArray(this.error.body)) {
            return this.error.body.map((item) => item.message).join(', ');
        }
        return this.error.body && this.error.body.message ? this.error.body.message : this.error.message;
    }

    handleStartChange(event) {
        this.startDate = event.target.value;
    }

    handleEndChange(event) {
        this.endDate = event.target.value;
    }

    refresh() {
        refreshApex(this.wiredDashboardResult);
    }

    handleRowAction(event) {
        if (event.detail.action.name !== 'view') {
            return;
        }

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: event.detail.row.id,
                objectApiName: 'Agent_Registry__c',
                actionName: 'view'
            }
        });
    }

    handleRequestRowAction(event) {
        if (event.detail.action.name !== 'view') {
            return;
        }

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: event.detail.row.id,
                objectApiName: 'Agent_Deployment_Request__c',
                actionName: 'view'
            }
        });
    }

    openAgents() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Agent_Registry__c',
                actionName: 'home'
            }
        });
    }

    newRequest() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Agent_Deployment_Request__c',
                actionName: 'new'
            }
        });
    }

    formatCurrency(value) {
        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD',
            maximumFractionDigits: 0
        }).format(Number(value || 0));
    }
}
