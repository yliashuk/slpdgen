#ifndef CONSTANTSDESCRIPTION_H
#define CONSTANTSDESCRIPTION_H

#include <vector>
#include "AppOptions.h"
#include "Analyzer/Formater.h"

class ConstantsDescription
{
public:
    ConstantsDescription();

    void setOption(AppOptions options);
    void setConstants(std::vector<Constant> constants);
    bool hasConstants() const;
    std::vector<std::string> declaration() const;
private:
    AppOptions _options;
    std::vector<Constant> _constants;
};

#endif // CONSTANTSDESCRIPTION_H
