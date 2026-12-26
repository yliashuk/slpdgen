#include "StdType.h"
#include <charconv>
#include <cctype>
#include <algorithm>
#include "Utils/StringUtils.h"

using namespace Utils;

bool StdType::isStd(std::string type)
{
    auto decomposed = decompose(type);
    return decomposed && decomposed->isStd();
}

bool StdType::isInteger(std::string type)
{
    return isSigned(type) || isUnsigned(type);
}

bool StdType::isSigned(std::string type)
{
    auto decomposed = decompose(type);
    return decomposed && decomposed->isSigned();
}

bool StdType::isUnsigned(std::string type)
{
    auto decomposed = decompose(type);
    return decomposed && decomposed->isUnsigned();
}

bool StdType::isFloat(std::string type)
{
    auto decomposed = decompose(type);
    return decomposed && decomposed->isFloat();
}

bool StdType::isBool(std::string type)
{
    auto decomposed = decompose(type);
    return decomposed && decomposed->isBool();
}

bool StdType::isChar(std::string type)
{
    auto decomposed = decompose(type);
    return decomposed && decomposed->isChar();
}

int StdType::sizeOf(std::string type)
{
    auto decomposed = decompose(type);
    return decomposed ? decomposed->bitsize : 0;
}

std::string StdType::prefix(std::string type)
{
    auto decomposed = decompose(type);
    return decomposed ? decomposed->prefix : std::string{};
}

std::optional<StdType::DecomposedType> StdType::decompose(std::string type)
{
    if(type == "bool"){
        return DecomposedType{"bool", 8};
    } else if(type == "char"){
        return DecomposedType{"char", 8};
    }

    auto digitIt = std::find_if(type.begin(), type.end(), [](auto ch){
        return std::isdigit(ch);
    });

    if (digitIt == type.begin() || digitIt == type.end()) {
        return std::nullopt;
    }

    std::size_t pos = std::distance(type.begin(), digitIt);
    const char* first = type.data() + pos;
    const char* last = type.data() + type.size();

    int val = 0;
    auto [ptr, ec] = std::from_chars(first, last, val);

    if (ec != std::errc{} || ptr != last) {
        return std::nullopt;
    }

    return DecomposedType{type.substr(0, pos), val};
}

bool StdType::DecomposedType::isSigned() const
{
    return prefix == "s" || prefix == "i";
}

bool StdType::DecomposedType::isUnsigned() const
{
    return prefix == "u";
}

bool StdType::DecomposedType::isInteger() const
{
    return isSigned() || isUnsigned();
}

bool StdType::DecomposedType::isFloat() const
{
    return prefix == "f";
}

bool StdType::DecomposedType::isBool() const
{
    return prefix == "bool";
}

bool StdType::DecomposedType::isChar() const
{
    return prefix == "char";
}

bool StdType::DecomposedType::isStd() const
{
    return isInteger() || isFloat() || isBool();
}
