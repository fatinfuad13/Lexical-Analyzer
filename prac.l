%option noyywrap // * ensures that there is no need to look for another file after first EOF
                 // * yywrap() returns 1 if there are no more files to scan, else it returns 0
                 // * this options avoids our need to manually return 1 from yywrap()

%{
    // * declarations, helper functions, global variables: these go directly to the C file that flex generates automatically
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int line_count = 1;
int error_count = 0;
FILE* tokenout;
FILE* logout;

char string_buffer[4096]; // * processed text, special characters like newline are applied then shown
char log_buffer[4096] // * exactly the text typed in the source program 

int string_start_line = 0;


void print_keyword(const char* token, const char* lexeme)
{
    fprintf(tokenout, "<%s> ", token); // * <INT> 
    fprintf(logout, "Line No. %d: Token %s Lexeme %s found.\n", line_count, token, lexeme);
}

void print_operator(const char* token, const char* lexeme)
{
    fprintf(tokenout, "<%s, %s> ", token, lexeme); // * <ADDOP, +>
    fprintf(logout, "Line No. %d: Token %s Lexeme %s found.\n", line_count, token, lexeme);
}

void report_error(const char* error_msg, const char* lexeme)
{
    error_count++;
    fprintf(logout, "Line No. %d: %s %s\n", line_count, error_msg, lexeme);
}

%}

%x MULTI_COMMENT
%x SINGLE_COMMENT
%x STRING_STATE

// * Definition section contains reusable regular expressions that we can use while defining rules
// * Helps us to avoid repetitive writing of regex expressions

WHITESPACE      [ \t\f\r\v]+
NEWLINE         \n
DIGIT           [0-9]
LETTER          [a-zA-Z]
ID              [a-zA-Z_][a-zA-Z0-9_]*

INTEGER         {DIGIT}+
FLOAT           ({DIGIT}*\.{DIGIT}+|{DIGIT}+\.)([eE][+-]?{DIGIT}+)?|{DIGIT}+[eE][+-]?{DIGIT}+

CHAR_CONST      '([^\n'\\]|\\[nt\\'afrbv0])'
MULTI_CHAR      '([^\n'\\]|\\[nt\\'afrbv0]){2,}'
UNFINISHED_CHAR '([^\n'\\]|\\[nt\\'afrbv0])*
EMPTY_CHAR      ''

TOO_MANY_DEC    ({DIGIT}*\.{DIGIT}+)\.[0-9\.eE+-]*      // * we need to clearly define errors and hence the last *
ILL_FORMED_NUM  ({DIGIT}*\.{DIGIT}+|{DIGIT}+)[eE][+-]?({DIGIT}*\.{DIGIT}*|[0-9\.eE+-]*)
INVALID_SUFFIX  {INTEGER}{ID}|{FLOAT}{ID}

%%
{WHITESPACE}    { /* Do nothing */ }
{NEWLINE}       { line_count++; }

"if"            { print_keyword("IF", yytext); }
"else"          { print_keyword("ELSE", yytext); }
"goto"          { print_keyword("GOTO", yytext); }
"for"           { print_keyword("FOR", yytext); }
"while"         { print_keyword("WHILE", yytext); }
"long"          { print_keyword("LONG", yytext); }
"do"            { print_keyword("DO", yytext); }
"break"         { print_keyword("BREAK", yytext); }
"short"         { print_keyword("SHORT", yytext); }
"int"           { print_keyword("INT", yytext); }
"char"          { print_keyword("CHAR", yytext); }
"static"        { print_keyword("STATIC", yytext); }
"float"         { print_keyword("FLOAT", yytext); }
"double"        { print_keyword("DOUBLE", yytext); }
"unsigned"      { print_keyword("UNSIGNED", yytext); }
"void"          { print_keyword("VOID", yytext); }
"return"        { print_keyword("RETURN", yytext); }
"switch"        { print_keyword("SWITCH", yytext); }
"case"          { print_keyword("CASE", yytext); }
"default"       { print_keyword("DEFAULT", yytext); }
"continue"      { print_keyword("CONTINUE", yytext); }

"+"|"-"         { print_operator("ADDOP", yytext); }
"*"|"/"|"%"     { print_operator("MULOP", yytext); }
"++"|"--"       { print_operator("INCOP", yytext); }
"<"|"<="|">"|">="|"=="|"!=" { print_operator("RELOP", yytext); }
"="             { print_operator("ASSIGNOP", yytext); }
"&&"|"||"       { print_operator("LOGICOP", yytext); }
"!"             { print_operator("NOT", yytext); }
"("             { print_operator("LPAREN", yytext); }
")"             { print_operator("RPAREN", yytext); }
"{"             { print_operator("LCURL", yytext); }
"}"             { print_operator("RCURL", yytext); }
"["             { print_operator("LTHIRD", yytext); }
"]"             { print_operator("RTHIRD", yytext); }
","             { print_operator("COMMA", yytext); }
";"             { print_operator("SEMICOLON", yytext); }


{INTEGER}       {
                    fprintf(tokenout, "<CONST_INT, %s> ", yytext);
                    fprintf(logout, "Line No. %d: Token CONST_INT Lexeme %s found.\n", line_count, yytext);
                }

{FLOAT}         {
                    fprintf(tokenout, "<CONST_FLOAT, %s> ", yytext);
                    fprintf(logout, "Line No. %d: Token CONST_FLOAT Lexeme %s found.\n", line_count, yytext);
                }


{CHAR_CONST}    {
                    // Basic extraction for logging. Escape sequence handling needs custom C logic in a full implementation.
                    char actual_char = yytext[1];
                    if (yytext[1] == '\\') {
                        switch(yytext[2]) {
                            case 'n': actual_char = '\n'; break;
                            case 't': actual_char = '\t'; break;
                            case '\\': actual_char = '\\'; break;
                            case '\'': actual_char = '\''; break;
                            // Add other specific escapes as needed
                        }
                    }
                    fprintf(tokenout, "<CONST_CHAR, %c> ", actual_char);
                    fprintf(logout, "Line No. %d: Token CONST_CHAR Lexeme %s found.\n", line_count, yytext);
                }

{ID}            {
                    fprintf(tokenout, "<ID, %s> ", yytext);
                    fprintf(logout, "Line No. %d: Token ID Lexeme %s found.\n", line_count, yytext);
                }


%%