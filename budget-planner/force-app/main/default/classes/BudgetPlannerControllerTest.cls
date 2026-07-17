@IsTest
private class BudgetPlannerControllerTest {
    @IsTest
    static void saveAndDashboardFlow() {
        Expense_Category__c category = new Expense_Category__c(
            Category_Name__c = 'Food',
            Active__c = true
        );
        insert category;

        Date monthStart = Date.today().toStartOfMonth();

        Test.startTest();
        Id budgetId = BudgetPlannerController.saveMonthlyBudget(monthStart, 1500, null);
        BudgetPlannerController.saveExpense(monthStart, 20, category.Id, 'Lunch', budgetId);
        BudgetPlannerController.saveExpense(monthStart.addDays(1), 35, category.Id, 'Groceries', budgetId);
        BudgetPlannerController.DashboardData data = BudgetPlannerController.getDashboardData(monthStart);
        Test.stopTest();

        System.assertNotEquals(null, budgetId);
        System.assertEquals(1500, data.monthlyBudget);
        System.assertEquals(55, data.monthlySpent);
        System.assertEquals(1445, data.monthlyRemaining);
        System.assertEquals(2, data.recentExpenses.size());
        System.assert(data.dailyTrend.size() > 0, 'Expected daily trend points.');
        System.assertEquals('Food', data.categorySpend[0].categoryName);
    }

    @IsTest
    static void categoryMethodsWork() {
        Test.startTest();
        Id categoryId = BudgetPlannerController.saveCategory('Transport', '#0369a1', 'Bus and metro');
        List<BudgetPlannerController.CategoryOption> options = BudgetPlannerController.getCategories();
        Test.stopTest();

        System.assertNotEquals(null, categoryId);
        System.assert(options.size() > 0, 'Expected at least one active category.');
    }
}
