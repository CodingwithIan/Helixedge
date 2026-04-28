import re

with open('ext/compute_engine/src/basecaller.cpp', 'r') as f:
    cpp = f.read()

# Need to properly shape the tensor and handle batching.
cpp = cpp.replace('struct ggml_tensor *input_f32 = ggml_new_tensor_1d(ctx, GGML_TYPE_F32, n);', 
'''const int64_t n_per_read = n / batch_size;
struct ggml_tensor *input_f32 = ggml_new_tensor_2d(ctx, GGML_TYPE_F32, n_per_read, batch_size);''')

cpp = cpp.replace('for (int64_t i = 0; i < n; ++i)', 'for (int64_t i = 0; i < n; ++i)') # same
cpp = cpp.replace('struct ggml_tensor *input_2d = ggml_reshape_2d(ctx, input_f32, n, CONV_IN_CH);',
'struct ggml_tensor *input_2d = ggml_reshape_3d(ctx, input_f32, n_per_read, CONV_IN_CH, batch_size);')

# Let's just create a for loop block if it's easier, or return vectors.
# My previous replacement put "return rust::Vec<rust::String>();" everywhere.
with open('ext/compute_engine/src/basecaller.cpp', 'w') as f:
    f.write(cpp)

