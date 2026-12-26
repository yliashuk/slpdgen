#ifndef STDTYPE_H
#define STDTYPE_H

#include <string>
#include <optional>

class StdType
{
public:
    struct DecomposedType
    {
        std::string prefix;
        int bitsize;

        bool isSigned() const;
        bool isUnsigned() const;
        bool isInteger() const;
        bool isFloat() const;
        bool isBool() const;
        bool isChar() const;
        bool isStd() const;
    };

    StdType() = delete;

    static bool isStd(std::string type);
    static bool isInteger(std::string type);
    static bool isSigned(std::string type);
    static bool isUnsigned(std::string type);
    static bool isFloat(std::string type);
    static bool isBool(std::string type);
    static bool isChar(std::string type);

    static int sizeOf(std::string type);
    static std::string prefix(std::string type);

    static std::optional<DecomposedType> decompose(std::string type);
};

#endif // STDTYPE_H
