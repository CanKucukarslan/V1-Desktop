// Compatibility for the Godot ANGLE static libraries on MSVC 14.44.
#define _USE_STD_VECTOR_ALGORITHMS 0
#include <algorithm>
#include <cstdint>
#include <string_view>
extern "C" {
const void* __stdcall __std_min_element_8u(const void* a,const void* b) noexcept {
    return std::min_element(static_cast<const uint64_t*>(a),static_cast<const uint64_t*>(b));
}
const void* __stdcall __std_max_element_4i(const void* a,const void* b) noexcept {
    return std::max_element(static_cast<const int*>(a),static_cast<const int*>(b));
}
const void* __stdcall __std_max_element_f_(const void* a,const void* b) noexcept {
    return std::max_element(static_cast<const float*>(a),static_cast<const float*>(b));
}
void __stdcall __std_rotate(void* a,void* m,void* b) noexcept {
    std::rotate(static_cast<unsigned char*>(a),static_cast<unsigned char*>(m),static_cast<unsigned char*>(b));
}
size_t __stdcall __std_find_first_not_of_trivial_pos_1(const void* a,size_t len,const void* set,size_t n) noexcept {
    return std::string_view(static_cast<const char*>(a),len).find_first_not_of(static_cast<const char*>(set),0,n);
}
size_t __stdcall __std_find_last_not_of_trivial_pos_1(const void* a,size_t len,const void* set,size_t n) noexcept {
    return std::string_view(static_cast<const char*>(a),len).find_last_not_of(static_cast<const char*>(set),std::string_view::npos,n);
}
}
