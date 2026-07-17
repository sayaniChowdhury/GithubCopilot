public with sharing class BudgetPlannerController {
    public class CategoryOption {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
    }

    public class DailyPoint {
        @AuraEnabled public Date expenseDate;
        @AuraEnabled public Decimal total;
    }

    public class CategorySummary {
        @AuraEnabled public Id categoryId;
        @AuraEnabled public String categoryName;
        @AuraEnabled public Decimal spent;
    }

    public class DashboardData {
        @AuraEnabled public Decimal monthlyBudget;
        @AuraEnabled public Decimal monthlySpent;
        @AuraEnabled public Decimal monthlyRemaining;
        @AuraEnabled public List<DailyPoint> dailyTrend;
        @AuraEnabled public List<CategorySummary> categorySpend;
        @AuraEnabled public List<Daily_Expense__c> recentExpenses;
    }

    @AuraEnabled(cacheable=true)
    public static List<CategoryOption> getCategories() {
        List<CategoryOption> options = new List<CategoryOption>();
        for (Expense_Category__c category : [
            SELECT Id, Category_Name__c
            FROM Expense_Category__c
            WHERE Active__c = true
            ORDER BY Category_Name__c ASC
        ]) {
            CategoryOption item = new CategoryOption();
            item.id = category.Id;
            item.name = category.Category_Name__c;
            options.add(item);
        }
        return options;
    }

    @AuraEnabled
    public static Id saveCategory(String categoryName, String colorHex, String description) {
        Expense_Category__c category = new Expense_Category__c(
            Category_Name__c = categoryName,
            Color_Hex__c = colorHex,
            Description__c = description,
            Active__c = true
        );
        insert category;
        return category.Id;
    }

    @AuraEnabled
    public static Id saveMonthlyBudget(Date monthStartDate, Decimal monthlyBudget, Id categoryId) {
        Budget_Plan__c plan = new Budget_Plan__c(
            Month__c = monthStartDate,
            Monthly_Budget__c = monthlyBudget,
            Category__c = categoryId,
            Is_Active__c = true
        );
        insert plan;
        return plan.Id;
    }

    @AuraEnabled
    public static Id saveExpense(Date expenseDate, Decimal amount, Id categoryId, String notes, Id budgetPlanId) {
        Daily_Expense__c expense = new Daily_Expense__c(
            Expense_Date__c = expenseDate,
            Amount__c = amount,
            Category__c = categoryId,
            Notes__c = notes,
            Budget_Plan__c = budgetPlanId
        );
        insert expense;
        return expense.Id;
    }

    @AuraEnabled(cacheable=true)
    public static DashboardData getDashboardData(Date monthStartDate) {
        Date startDate = Date.newInstance(monthStartDate.year(), monthStartDate.month(), 1);
        Date endDate = startDate.addMonths(1).addDays(-1);

        DashboardData output = new DashboardData();
        output.dailyTrend = new List<DailyPoint>();
        output.categorySpend = new List<CategorySummary>();

        List<Budget_Plan__c> plans = [
            SELECT Id, Monthly_Budget__c
            FROM Budget_Plan__c
            WHERE Month__c = :startDate
            AND Is_Active__c = true
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        output.monthlyBudget = plans.isEmpty() ? 0 : plans[0].Monthly_Budget__c;

        Decimal monthlySpent = 0;
        for (AggregateResult row : [
            SELECT SUM(Amount__c) total
            FROM Daily_Expense__c
            WHERE Expense_Date__c >= :startDate
            AND Expense_Date__c <= :endDate
        ]) {
            monthlySpent = (Decimal) row.get('total');
        }
        output.monthlySpent = monthlySpent == null ? 0 : monthlySpent;
        output.monthlyRemaining = output.monthlyBudget - output.monthlySpent;

        for (AggregateResult row : [
            SELECT Expense_Date__c expenseDate, SUM(Amount__c) total
            FROM Daily_Expense__c
            WHERE Expense_Date__c >= :startDate
            AND Expense_Date__c <= :endDate
            GROUP BY Expense_Date__c
            ORDER BY Expense_Date__c ASC
        ]) {
            DailyPoint point = new DailyPoint();
            point.expenseDate = (Date) row.get('expenseDate');
            point.total = (Decimal) row.get('total');
            output.dailyTrend.add(point);
        }

        for (AggregateResult row : [
            SELECT Category__c categoryId, Category__r.Category_Name__c categoryName, SUM(Amount__c) spent
            FROM Daily_Expense__c
            WHERE Expense_Date__c >= :startDate
            AND Expense_Date__c <= :endDate
            GROUP BY Category__c, Category__r.Category_Name__c
            ORDER BY SUM(Amount__c) DESC
        ]) {
            CategorySummary summary = new CategorySummary();
            summary.categoryId = (Id) row.get('categoryId');
            summary.categoryName = (String) row.get('categoryName');
            summary.spent = (Decimal) row.get('spent');
            output.categorySpend.add(summary);
        }

        output.recentExpenses = [
            SELECT Id, Expense_Date__c, Amount__c, Notes__c, Category__c, Category__r.Category_Name__c
            FROM Daily_Expense__c
            WHERE Expense_Date__c >= :startDate
            AND Expense_Date__c <= :endDate
            ORDER BY Expense_Date__c DESC, CreatedDate DESC
            LIMIT 50
        ];

        return output;
    }
}
