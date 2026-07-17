import { LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getCategories from '@salesforce/apex/BudgetPlannerController.getCategories';
import getDashboardData from '@salesforce/apex/BudgetPlannerController.getDashboardData';
import saveCategoryApex from '@salesforce/apex/BudgetPlannerController.saveCategory';
import saveExpenseApex from '@salesforce/apex/BudgetPlannerController.saveExpense';
import saveMonthlyBudgetApex from '@salesforce/apex/BudgetPlannerController.saveMonthlyBudget';

const EXPENSE_COLUMNS = [
    { label: 'Date', fieldName: 'Expense_Date__c', type: 'date' },
    { label: 'Category', fieldName: 'CategoryName' },
    { label: 'Amount', fieldName: 'Amount__c', type: 'currency' },
    { label: 'Notes', fieldName: 'Notes__c' }
];

export default class BudgetPlannerApp extends LightningElement {
    expenseColumns = EXPENSE_COLUMNS;

    @track categoryOptions = [];
    @track expenses = [];
    @track categorySpend = [];

    monthStartDate = this.getCurrentMonthStart();
    expenseDate = new Date().toISOString().slice(0, 10);
    expenseAmount;
    expenseCategory;
    expenseNotes;

    budgetAmount;
    budgetCategory;

    newCategoryName;
    newCategoryColor = '#0ea5e9';
    newCategoryDescription;

    monthlyBudget = 0;
    monthlySpent = 0;
    monthlyRemaining = 0;

    connectedCallback() {
        this.loadAll();
    }

    get remainingClass() {
        return this.monthlyRemaining >= 0 ? 'kpi-value remaining' : 'kpi-value overspent';
    }

    get monthlyBudgetFormatted() {
        return this.formatCurrency(this.monthlyBudget);
    }

    get monthlySpentFormatted() {
        return this.formatCurrency(this.monthlySpent);
    }

    get monthlyRemainingFormatted() {
        return this.formatCurrency(this.monthlyRemaining);
    }

    get categorySpendBars() {
        if (!this.categorySpend.length) {
            return [];
        }

        const maxValue = Math.max(...this.categorySpend.map((item) => Number(item.spent || 0)));
        return this.categorySpend.map((item) => {
            const spent = Number(item.spent || 0);
            const width = maxValue > 0 ? Math.round((spent / maxValue) * 100) : 0;
            return {
                id: item.categoryId,
                name: item.categoryName,
                valueLabel: this.formatCurrency(spent),
                style: `width:${width}%;`
            };
        });
    }

    handleExpenseDate(event) {
        this.expenseDate = event.target.value;
    }

    handleExpenseAmount(event) {
        this.expenseAmount = event.target.value;
    }

    handleExpenseCategory(event) {
        this.expenseCategory = event.target.value;
    }

    handleExpenseNotes(event) {
        this.expenseNotes = event.target.value;
    }

    handleMonthStart(event) {
        this.monthStartDate = event.target.value;
        this.loadDashboard();
    }

    handleBudgetAmount(event) {
        this.budgetAmount = event.target.value;
    }

    handleBudgetCategory(event) {
        this.budgetCategory = event.target.value;
    }

    handleCategoryName(event) {
        this.newCategoryName = event.target.value;
    }

    handleCategoryColor(event) {
        this.newCategoryColor = event.target.value;
    }

    handleCategoryDescription(event) {
        this.newCategoryDescription = event.target.value;
    }

    async loadAll() {
        await Promise.all([this.loadCategories(), this.loadDashboard()]);
    }

    async loadCategories() {
        const categories = await getCategories();
        this.categoryOptions = categories.map((item) => ({
            label: item.name,
            value: item.id
        }));

        if (!this.expenseCategory && this.categoryOptions.length > 0) {
            this.expenseCategory = this.categoryOptions[0].value;
        }
    }

    async loadDashboard() {
        const data = await getDashboardData({ monthStartDate: this.monthStartDate });
        this.monthlyBudget = Number(data.monthlyBudget || 0);
        this.monthlySpent = Number(data.monthlySpent || 0);
        this.monthlyRemaining = Number(data.monthlyRemaining || 0);
        this.categorySpend = data.categorySpend || [];
        this.expenses = (data.recentExpenses || []).map((row) => ({
            ...row,
            CategoryName: row.Category__r ? row.Category__r.Category_Name__c : ''
        }));
    }

    async saveExpense() {
        if (!this.expenseDate || !this.expenseAmount || !this.expenseCategory) {
            this.showToast('Missing data', 'Please provide date, amount, and category.', 'error');
            return;
        }

        await saveExpenseApex({
            expenseDate: this.expenseDate,
            amount: Number(this.expenseAmount),
            categoryId: this.expenseCategory,
            notes: this.expenseNotes,
            budgetPlanId: null
        });

        this.expenseAmount = null;
        this.expenseNotes = null;
        this.showToast('Saved', 'Expense added successfully.', 'success');
        await this.loadDashboard();
    }

    async saveBudget() {
        if (!this.monthStartDate || !this.budgetAmount) {
            this.showToast('Missing data', 'Month and budget amount are required.', 'error');
            return;
        }

        await saveMonthlyBudgetApex({
            monthStartDate: this.monthStartDate,
            monthlyBudget: Number(this.budgetAmount),
            categoryId: this.budgetCategory || null
        });

        this.showToast('Saved', 'Monthly budget saved.', 'success');
        await this.loadDashboard();
    }

    async saveCategory() {
        if (!this.newCategoryName) {
            this.showToast('Missing data', 'Category name is required.', 'error');
            return;
        }

        await saveCategoryApex({
            categoryName: this.newCategoryName,
            colorHex: this.newCategoryColor,
            description: this.newCategoryDescription
        });

        this.newCategoryName = null;
        this.newCategoryDescription = null;
        this.showToast('Saved', 'Category added.', 'success');
        await this.loadCategories();
    }

    getCurrentMonthStart() {
        const now = new Date();
        return `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-01`;
    }

    formatCurrency(value) {
        return new Intl.NumberFormat('en-US', { style: 'currency', currency: 'USD' }).format(value || 0);
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}
