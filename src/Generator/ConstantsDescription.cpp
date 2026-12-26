#include "ConstantsDescription.h"
#include "Utils/StringUtils.h"

using namespace CppConstructs;

ConstantsDescription::ConstantsDescription() {}

void ConstantsDescription::setOption(AppOptions options)
{
    _options = options;
}

void ConstantsDescription::setConstants(std::vector<Constant> constants)
{
    _constants = constants;
}

bool ConstantsDescription::hasConstants() const
{
    return !_constants.empty();
}

std::vector<string> ConstantsDescription::declaration() const
{
    auto toStrings = [](const Constant& c){return Strings{c.name, c.value};};

    if(_options.isC)
    {
        auto format = fmt("#define %s_%s %s", {toUpper(_options.fileName)});
        return fmt(format, _constants, toStrings);
    }
    return fmt("inline constexpr auto %s = %s;", _constants, toStrings);
}
