#ifndef SYMBOL_TABLE_H
#define SYMBOL_TABLE_H

#include <stdio.h>
#include <iostream>
#include <string>

using namespace std;

inline unsigned int SDBMHash(const string &str) {
    unsigned int hash = 0;
    for (char c : str) {
        hash = (unsigned char)c + (hash << 6) + (hash << 16) - hash;
    }
    return hash;
}

class SymbolInfo {
private:
    string name;
    string type;

public:
    SymbolInfo* next;

    SymbolInfo(const string &name, const string &type, SymbolInfo* next = nullptr) {
        this->name = name;
        this->type = type;
        this->next = next;
    }

    string getSymbolName() const { return name; }
    string getSymbolType() const { return type; }
    void setSymbolName(const string &name) { this->name = name; }
    void setSymbolType(const string &type) { this->type = type; }

    ~SymbolInfo() {
        delete next;
    }
};

class ScopeTable {
private:
    ScopeTable* parent_scope;
    SymbolInfo** buckets;
    string id;
    unsigned int num_buckets;
    int child_count;

public:
    ScopeTable(string id, unsigned int num_buckets, ScopeTable* parent_scope = nullptr) {
        this->id = id;
        this->num_buckets = num_buckets;
        this->parent_scope = parent_scope;
        this->child_count = 0;
        this->buckets = new SymbolInfo*[num_buckets];

        for (unsigned int i = 0; i < num_buckets; i++) {
            buckets[i] = nullptr;
        }
    }

    string getScopeID() const { return id; }
    int getChildCount() const { return child_count; }
    void incrementChildCount() { child_count++; }

    // Modified to track the specific chain position for the error message
    SymbolInfo* lookUp(const string &name, int &bucket, int &pos) {
        bucket = SDBMHash(name) % num_buckets;
        SymbolInfo* syminfo = buckets[bucket];
        pos = 0;

        while (syminfo != nullptr) {
            if (syminfo->getSymbolName() == name) return syminfo;
            syminfo = syminfo->next;
            pos++;
        }
        return nullptr;
    }

    bool insert(const string &name, const string &type) {
        int dummy_bucket, dummy_pos;
        if (lookUp(name, dummy_bucket, dummy_pos) != nullptr) return false;

        SymbolInfo* toInsert = new SymbolInfo(name, type);
        unsigned int bucket_pos = SDBMHash(name) % num_buckets;

        if (buckets[bucket_pos] == nullptr) {
            buckets[bucket_pos] = toInsert;
        } else {
            SymbolInfo* curr = buckets[bucket_pos];
            while (curr->next != nullptr) {
                curr = curr->next;
            }
            curr->next = toInsert;
        }
        return true;
    }

    void print(FILE *out) {
        fprintf(out, "ScopeTable # %s\n", id.c_str());
        for (unsigned int i = 0; i < num_buckets; i++) {
            if (buckets[i] != nullptr) {
                fprintf(out, "%d --> ", i); // 0-indexed bucket printing
                SymbolInfo* syminfo = buckets[i];
                while (syminfo != nullptr) {
                    fprintf(out, "< %s : %s >", syminfo->getSymbolName().c_str(), syminfo->getSymbolType().c_str());
                    syminfo = syminfo->next;
                }
                fprintf(out, "\n");
            }
        }
    }

    ScopeTable* getParentScope() const { return parent_scope; }
    bool isRoot() const { return parent_scope == nullptr; }

    ~ScopeTable() {
        for (unsigned int i = 0; i < num_buckets; i++) {
            delete buckets[i];
        }
        delete[] buckets;
    }
};

class SymbolTable {
private:
    ScopeTable* currentScope;
    unsigned int num_buckets;

public:
    SymbolTable(unsigned int num_buckets = 7) {
        this->num_buckets = num_buckets;
        this->currentScope = nullptr;
        enterScope(); // Automatically creates ScopeTable # 1
    }

    string getCurrentScopeId() {
        if (currentScope != nullptr) return currentScope->getScopeID();
        return "";
    }

    SymbolInfo* lookUp(const string &name, int &bucket, int &pos) {
        if (currentScope != nullptr) return currentScope->lookUp(name, bucket, pos);
        return nullptr;
    }

    bool insert(const string &name, const string &type) {
        return currentScope->insert(name, type);
    }

    void enterScope() {
        if (currentScope == nullptr) {
            currentScope = new ScopeTable("1", num_buckets, nullptr);
        } else {
            currentScope->incrementChildCount();
            string new_id = currentScope->getScopeID() + "." + to_string(currentScope->getChildCount());
            currentScope = new ScopeTable(new_id, num_buckets, currentScope);
        }
    }

    void exitScope() {
        if (currentScope == nullptr || currentScope->isRoot()) return;

        ScopeTable* exitedScope = currentScope;
        currentScope = currentScope->getParentScope();
        delete exitedScope;
    }

    void printAllScopes(FILE *out) {
        ScopeTable* scope = currentScope;
        while (scope != nullptr) {
            scope->print(out);
            scope = scope->getParentScope();
        }
        fprintf(out, "\n"); // Add required newline after dumping scopes
    }

    ~SymbolTable() {
        while (currentScope != nullptr) {
            ScopeTable* parent = currentScope->getParentScope();
            delete currentScope;
            currentScope = parent;
        }
    }
};

#endif