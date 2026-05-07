@IsTest
private class R4AFormulaValidatorTest {
    @IsTest
    static void acceptsKnownVariablesAndMath() {
        R4AFormulaValidator.ValidationResult result = R4AFormulaValidator.validateFormula(
            '(Revenue_Influenced + Cost_Saved - Operating_Cost) / Operating_Cost',
            new List<String>{ 'Revenue_Influenced', 'Cost_Saved', 'Operating_Cost' }
        );

        System.assertEquals(true, result.valid, result.message);
        System.assertEquals(3, result.variables.size());
    }

    @IsTest
    static void rejectsUnknownVariables() {
        R4AFormulaValidator.ValidationResult result = R4AFormulaValidator.validateFormula(
            'Revenue_Influenced + Secret_Field',
            new List<String>{ 'Revenue_Influenced' }
        );

        System.assertEquals(false, result.valid);
        System.assert(result.message.contains('Unknown ROI variable'), result.message);
    }

    @IsTest
    static void rejectsReservedKeywords() {
        R4AFormulaValidator.ValidationResult result = R4AFormulaValidator.validateFormula(
            'SELECT + Cost_Saved',
            new List<String>{ 'Cost_Saved', 'SELECT' }
        );

        System.assertEquals(false, result.valid);
        System.assert(result.message.contains('Reserved keyword'), result.message);
    }

    @IsTest
    static void rejectsUnbalancedParentheses() {
        R4AFormulaValidator.ValidationResult result = R4AFormulaValidator.validateFormula(
            '(Cost_Saved + Operating_Cost',
            new List<String>{ 'Cost_Saved', 'Operating_Cost' }
        );

        System.assertEquals(false, result.valid);
        System.assert(result.message.contains('parenthesis'), result.message);
    }
}
