public inherited sharing class R4AFormulaValidator {
    private static final Set<String> RESERVED_WORDS = new Set<String>{
        'SELECT',
        'FROM',
        'WHERE',
        'INSERT',
        'UPDATE',
        'DELETE',
        'UPSERT',
        'MERGE',
        'UNDELETE',
        'APEX',
        'SYSTEM',
        'DATABASE',
        'EXECUTE',
        'CLASS',
        'TRIGGER'
    };

    public class ValidationResult {
        @AuraEnabled public Boolean valid { get; set; }
        @AuraEnabled public String message { get; set; }
        @AuraEnabled public List<String> variables { get; set; }

        public ValidationResult() {
            valid = false;
            message = '';
            variables = new List<String>();
        }
    }

    @AuraEnabled(cacheable=true)
    public static ValidationResult validateFormula(String formulaText, List<String> allowedVariables) {
        Set<String> allowed = new Set<String>();
        if (allowedVariables != null) {
            for (String variableName : allowedVariables) {
                if (!String.isBlank(variableName)) {
                    allowed.add(variableName.trim().toUpperCase());
                }
            }
        }

        return validate(formulaText, allowed);
    }

    public static ValidationResult validate(String formulaText, Set<String> allowedVariables) {
        Set<String> foundVariables = new Set<String>();
        if (String.isBlank(formulaText)) {
            return invalid('Formula text is required.', foundVariables);
        }

        Set<String> allowed = allowedVariables == null ? new Set<String>() : allowedVariables;
        Integer parenDepth = 0;
        Boolean expectOperand = true;
        Integer i = 0;

        while (i < formulaText.length()) {
            String current = formulaText.substring(i, i + 1);

            if (String.isBlank(current)) {
                i++;
                continue;
            }

            if (isNameStart(current)) {
                if (!expectOperand) {
                    return invalid('Missing operator before variable near position ' + (i + 1) + '.', foundVariables);
                }

                Integer startIndex = i;
                i++;
                while (i < formulaText.length() && isNamePart(formulaText.substring(i, i + 1))) {
                    i++;
                }

                String variableName = formulaText.substring(startIndex, i);
                String normalized = variableName.toUpperCase();
                if (RESERVED_WORDS.contains(normalized)) {
                    return invalid('Reserved keyword "' + variableName + '" is not allowed in ROI formulas.', foundVariables);
                }
                if (!allowed.contains(normalized)) {
                    return invalid('Unknown ROI variable "' + variableName + '".', foundVariables);
                }

                foundVariables.add(variableName);
                expectOperand = false;
                continue;
            }

            if (isDigit(current) || current == '.') {
                if (!expectOperand) {
                    return invalid('Missing operator before number near position ' + (i + 1) + '.', foundVariables);
                }

                Integer startIndex = i;
                Boolean hasDigit = false;
                Boolean hasDecimal = false;
                while (i < formulaText.length()) {
                    String digitCandidate = formulaText.substring(i, i + 1);
                    if (isDigit(digitCandidate)) {
                        hasDigit = true;
                        i++;
                    } else if (digitCandidate == '.' && !hasDecimal) {
                        hasDecimal = true;
                        i++;
                    } else {
                        break;
                    }
                }

                if (!hasDigit) {
                    return invalid('Invalid number near position ' + (startIndex + 1) + '.', foundVariables);
                }
                expectOperand = false;
                continue;
            }

            if (current == '(') {
                if (!expectOperand) {
                    return invalid('Missing operator before "(" near position ' + (i + 1) + '.', foundVariables);
                }
                parenDepth++;
                expectOperand = true;
                i++;
                continue;
            }

            if (current == ')') {
                if (expectOperand) {
                    return invalid('Missing value before ")" near position ' + (i + 1) + '.', foundVariables);
                }
                if (parenDepth == 0) {
                    return invalid('Closing parenthesis has no matching opening parenthesis.', foundVariables);
                }
                parenDepth--;
                expectOperand = false;
                i++;
                continue;
            }

            if (isOperator(current)) {
                if (expectOperand) {
                    return invalid('Operator "' + current + '" needs a value before it.', foundVariables);
                }
                expectOperand = true;
                i++;
                continue;
            }

            return invalid('Unsupported character "' + current + '" near position ' + (i + 1) + '.', foundVariables);
        }

        if (parenDepth != 0) {
            return invalid('Opening parenthesis has no matching closing parenthesis.', foundVariables);
        }
        if (expectOperand) {
            return invalid('Formula cannot end with an operator or opening parenthesis.', foundVariables);
        }

        ValidationResult result = new ValidationResult();
        result.valid = true;
        result.message = 'Formula is valid.';
        result.variables = sortedVariables(foundVariables);
        return result;
    }

    private static ValidationResult invalid(String message, Set<String> variables) {
        ValidationResult result = new ValidationResult();
        result.valid = false;
        result.message = message;
        result.variables = sortedVariables(variables);
        return result;
    }

    private static List<String> sortedVariables(Set<String> variables) {
        List<String> sorted = new List<String>();
        if (variables != null) {
            sorted.addAll(variables);
        }
        sorted.sort();
        return sorted;
    }

    private static Boolean isNameStart(String value) {
        return 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz_'.contains(value);
    }

    private static Boolean isNamePart(String value) {
        return isNameStart(value) || isDigit(value);
    }

    private static Boolean isDigit(String value) {
        return '0123456789'.contains(value);
    }

    private static Boolean isOperator(String value) {
        return value == '+' || value == '-' || value == '*' || value == '/';
    }
}
