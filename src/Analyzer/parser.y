%{
#include <stdio.h>
#include <iostream>
#include <string>
#include <cstring>
#include <cstdlib>
#include "Analyzer/Analyzer.h"

Formater formater;
string currBlockName;
StructType strT;
EnumType enmType;

bool errorState = false;
bool isSuccess();
void errorPrint(ComplexStatus s);
long int GetNum(const char * string);
void yyerror(string s);

extern "C"{
        int curr_line = 1;
        int yylex(void);
        int yywrap(){return 1;}
}

%}

%union
{
        char *str;
};

//key words
%token KW_SECTION
%token KW_SECTION_END
%token KW_HEADER
%token KW_TYPE
%token KW_CODE
%token KW_ENUM
%token KW_STRUCT
%token KW_CONST

%token KW_S_BASE
%token KW_S_DEFINITIONS
%token KW_S_MESSAGES
%token KW_S_RULES

//other tokens
%token ST_BLOCK
%token END_BLOCK
%token LSQB   // symbol [
%token RSQB   // symbol ]
%token SEPARATOR
%token EQUAL
%token COLON
%token DOUBLE_COLON
%token THEREFORE
%token EMPTY
%token REVERSE
%token NONE
%token STRING
%token WORD
%token FLOAT
//u8 volume: from 0x00 to 0x0A
%token LOCAL
%token REMOTE
%token FROM
%token TO
%expect 2
%type <str> WORD STRING FLOAT const_val
//%right WORD
%start strt
%%
strt:
     | strt BLOCKS

BLOCKS:
        KW_SECTION KW_S_BASE
        s_base_contents_input
        KW_SECTION_END

        |KW_SECTION KW_S_DEFINITIONS
         s_definitions_contents_input
         KW_SECTION_END

        |KW_SECTION KW_S_MESSAGES
         s_messages_contents_input
         KW_SECTION_END

        |KW_SECTION KW_S_RULES {currBlockName = "SECTION RULES";}
         s_rules_contents_input
         KW_SECTION_END


s_base_contents_input:
             | s_base_contents_input s_base_contents
s_base_contents:
         KW_HEADER WORD ST_BLOCK
         {
            strT = Hdr; currBlockName = $2;
            auto status = formater.addStructDeclaration(strT,currBlockName);
            errorPrint(status);
         }
         data_struct_field_parse_input
         END_BLOCK
       | KW_TYPE WORD ST_BLOCK
         {
             enmType = Tp; currBlockName = $2;
             auto status = formater.addEnumDeclaration(enmType,currBlockName);
             errorPrint(status);
         }
         enum_field_parse_input
         END_BLOCK
       | KW_TYPE WORD COLON WORD ST_BLOCK
         {
             enmType = Tp; currBlockName = $2;
             auto status = formater.addEnumDeclaration(enmType,currBlockName, GetNum($4));
             errorPrint(status);
         }
         enum_field_parse_input
         END_BLOCK
       | KW_CODE WORD ST_BLOCK
         {
             enmType = Cd; currBlockName = $2/*.str*/;
             auto status = formater.addEnumDeclaration(enmType, currBlockName);
             errorPrint(status);
         }
         enum_field_parse_input
         END_BLOCK
       | KW_CODE WORD COLON WORD ST_BLOCK
         {
             enmType = Cd; currBlockName = $2/*.str*/;
             auto status = formater.addEnumDeclaration(enmType, currBlockName, GetNum($4));
             errorPrint(status);
         }
         enum_field_parse_input
         END_BLOCK

s_definitions_contents_input:
             | s_definitions_contents_input s_definitions_contents
s_definitions_contents:
               KW_STRUCT WORD ST_BLOCK
               {
                   strT = SmplStr;currBlockName = $2;
                   auto status = formater.addStructDeclaration(strT, $2);
                   errorPrint(status);
               }
               data_struct_field_parse_input
               END_BLOCK
             | KW_ENUM WORD ST_BLOCK
               {
                   enmType = SmplEnm;currBlockName = $2;
                   auto status = formater.addEnumDeclaration(enmType, $2);
                   errorPrint(status);
               }
               enum_field_parse_input
               END_BLOCK
             | KW_ENUM WORD COLON WORD ST_BLOCK
               {
                   enmType = SmplEnm;currBlockName = $2;
                   auto status = formater.addEnumDeclaration(enmType, $2, GetNum($4));
                   errorPrint(status);
               }
               enum_field_parse_input
               END_BLOCK
             | KW_CONST WORD EQUAL const_val
               {
                    formater.addConstant($2, $4);
               }

const_val: WORD | STRING | FLOAT

s_messages_contents_input:
             | s_messages_contents_input s_messages_contents
s_messages_contents:
               WORD ST_BLOCK
               {
                    strT = Pckt;
                    currBlockName = $1;
                    auto status = formater.addStructDeclaration(strT, $1);
                    errorPrint(status);
                }
               data_struct_field_parse_input
               END_BLOCK

s_rules_contents_input:
             | s_rules_contents_input s_rules_contents
s_rules_contents:
             rules_parse_input




data_struct_field_parse_input:
          | data_struct_field_parse_input data_struct_field_parse
data_struct_field_parse:
            WORD WORD
            {
                auto dataStruct = FieldInfoBuilder().setCommon($1, $2).build();
                auto status = formater.addStructField(strT, currBlockName, *dataStruct);
                errorPrint(status);
            }
          | WORD WORD LSQB WORD RSQB
            {
                uint64_t var = GetNum($4);
                unique_ptr<FieldInfo> dataStruct;
                auto builder = FieldInfoBuilder().setCommon($1, $2);
                if(var)
                    dataStruct = builder.setArraySize(var).build();
                else
                    dataStruct = builder.setArraySize($4).build();
                for(auto field : Formater::desugarField(*dataStruct)){
                    auto status = formater.addStructField(strT, currBlockName, field);
                    errorPrint(status);
                }
            }
          | WORD WORD LSQB RSQB
            {
                auto builder = FieldInfoBuilder().setCommon($1, $2);
                auto dataStruct = builder.setArraySize("u8").build();
                for(auto field : Formater::desugarField(*dataStruct)){
                    auto status = formater.addStructField(strT, currBlockName, field);
                    errorPrint(status);
                }
            }
          | WORD WORD EQUAL WORD
            {
                auto dataStruct = FieldInfoBuilder().setCommon($1, $2)
                                                    .setInitValue(GetNum($4))
                                                    .build();
                auto status = formater.addStructField(strT, currBlockName, *dataStruct);
                errorPrint(status);
            }
          | WORD WORD EQUAL LOCAL
            {
                    auto dataStruct = FieldInfoBuilder().setCommon($1, $2)
                                                        .setSpecialType("local")
                                                        .build();
                    auto status = formater.addStructField(strT, currBlockName,
                                                           *dataStruct);
                    errorPrint(status);
            }
          | WORD WORD EQUAL REMOTE
            {
                    auto dataStruct = FieldInfoBuilder().setCommon($1, $2)
                                                        .setSpecialType("remote")
                                                        .build();
                    auto status = formater.addStructField(strT, currBlockName,
                                                           *dataStruct);
                    errorPrint(status);
            }
          | WORD WORD COLON FROM WORD TO WORD
            {
                auto dataStruct = FieldInfoBuilder().setCommon($1, $2)
                                                    .setValRange(GetNum($5), (uint64_t)GetNum($7))
                                                    .build();
                auto status = formater.addStructField(strT, currBlockName, *dataStruct);
            }


enum_field_parse_input:
          | enum_field_parse_input enum_field_parse
enum_field_parse:
            WORD
            {
                auto status = formater.addEnumField(enmType,currBlockName, $1);
                errorPrint(status);
            }
          | WORD EQUAL WORD
            {
                auto status = formater.addEnumField(enmType,currBlockName, $1, GetNum($3));
                errorPrint(status);
            }

rules_parse_input:
          | rules_parse_input rules_parse
rules_parse:
            WORD DOUBLE_COLON WORD COLON WORD EMPTY THEREFORE NONE
            {
                Rule rule = RuleBuilder().command($3).sendType($5).build();

                auto status = formater.addRule(rule);
                errorPrint(status);    
            }
          | WORD DOUBLE_COLON WORD COLON WORD WORD THEREFORE NONE
            {
                Rule rule = RuleBuilder().command($3).sendType($5).
                        sendPacket($6).build();

                auto status = formater.addRule(rule);
                errorPrint(status);
            }
          | WORD DOUBLE_COLON WORD COLON WORD EMPTY THEREFORE WORD EMPTY
            {
                Rule rule = RuleBuilder().command($3).sendType($5).
                        responseType($8).build();

                auto status = formater.addRule(rule);
                errorPrint(status);
            }
          | WORD DOUBLE_COLON WORD COLON WORD WORD THEREFORE WORD EMPTY
            {
                Rule rule = RuleBuilder().command($3).sendType($5).sendPacket($6).
                        responseType($8).build();

                auto status = formater.addRule(rule);
                errorPrint(status);
            }
          | WORD DOUBLE_COLON WORD COLON WORD EMPTY THEREFORE WORD WORD
            {
                Rule rule = RuleBuilder().command($3).sendType($5).responseType($8).
                        responsePacket($9).build();

                auto status = formater.addRule(rule);
                errorPrint(status);
            }
          | WORD DOUBLE_COLON WORD COLON WORD WORD THEREFORE WORD WORD
            {
                Rule rule = RuleBuilder().command($3).sendType($5).sendPacket($6).responseType($8).
                        responsePacket($9).build();

                auto status = formater.addRule(rule);
                errorPrint(status);
            }
          | WORD DOUBLE_COLON WORD COLON WORD EMPTY THEREFORE WORD EMPTY REVERSE
            {
                cout << "warning:" << '"' << "reverse" << '"' << " unused"
                     << ", line:" << curr_line << endl;

                Rule rule = RuleBuilder().command($3).sendType($5).
                        responseType($8).build();

                auto status = formater.addRule(rule, true);
                errorPrint(status);
            }
          | WORD DOUBLE_COLON WORD COLON WORD WORD THEREFORE WORD EMPTY REVERSE
            {
                Rule rule = RuleBuilder().command($3).sendType($5).sendPacket($6).
                        responseType($8).build();

                auto status = formater.addRule(rule, true);
                errorPrint(status);
            }

%%

void yyerror(string s)
{
    cout<<s<<", token " << '"' << yylval.str << '"' << ", line:" << curr_line<<endl;
    errorState = true;
}

void errorPrint(ComplexStatus s)
{
    switch(s.status)
    {
        case DuplStruct:
            cout << "Duplicate struct:" << '"' << s.wrongName << '"' << " in the "
                 << '"' << currBlockName << '"' << ", line:" << curr_line<<endl;
        break;
        case DuplField:
            cout << "Duplicate field:" << '"' << s.wrongName << '"' << " in the "
                 << '"'<<currBlockName << '"' << ", line:" << curr_line<<endl;
        break;
        case EnumFieldNotContained:
            cout << "Field " << '"' << s.wrongName << '"'
                 << " is not contained in the " << '"' << currBlockName
                 << '"'<<", line:"<<curr_line<<endl;
        break;
        case StructNameNotContained:
            cout << "Struct " << '"' << s.wrongName << '"'
                 << " is not contained in the " << '"' << currBlockName << '"'
                 << ", line:"<<curr_line<<endl;
        break;
        case FieldNameNotContained:
            cout << "Undefined field " << '"' << s.wrongName << '"'
                 << " in the " << '"' << currBlockName << '"'
                 << ", line:"<<curr_line<<endl;
        break;
        case DefiningVarNotContained:
            cout << "Field " << '"' << s.wrongName << '"'
                 << " does not contain the definition of the length-determining "
                    "variable in the " << '"' << currBlockName << '"' << ", line:"
                 << curr_line<<endl;
        break;
        case ValueOutOfRange:
            cout << "Field " << '"' << s.wrongName << '"'
                 << " has a value exceeding the enum size "
                 << '"' << currBlockName << '"' << endl;
        break;
        case Ok:
        break;
    }
    if(s.status != Ok) errorState = true;
}

long int GetNum(const char * string)
{
    auto var = strtoull(string, NULL, 10);
    if(var == 0)
    {
        size_t found = std::string(string).find("0x");
        if(found == std::string::npos)
            found = std::string(string).find("0X");
        if(found != std::string::npos)
            var = strtoull(string, NULL, 16);
    }
    return var;
}

bool isSuccess()
{
    return !errorState;
}
