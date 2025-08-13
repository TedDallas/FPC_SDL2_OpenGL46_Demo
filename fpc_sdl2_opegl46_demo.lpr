program fpc_sdl2_opegl46_demo;

//program lasercube3d;

{$mode objfpc}{$H+}

uses
  {$IFDEF WINDOWS}
  Windows,
  {$ENDIF}
  {$IFDEF UNIX}
  cthreads,
  {$ENDIF}
  SysUtils, Math,
  SDL2, GL, GLext;

{$IFDEF WINDOWS}
// Force high performance GPU on Windows (NVIDIA/AMD)
var
  NvOptimusEnablement: DWORD = 1; // this export is specifically checked by NVIDIA Optimus drivers
  AmdPowerXpressRequestHighPerformance: DWORD = 1; // this export is specifically checked by AMD graphics card drivers

exports
  NvOptimusEnablement,
  AmdPowerXpressRequestHighPerformance;
{$ENDIF}

const
  WINDOW_WIDTH = 1920;
  WINDOW_HEIGHT = 1080;

  // Add OpenGL 4.6 specific constants if not defined
  GL_DEBUG_OUTPUT = $92E0;
  GL_DEBUG_OUTPUT_SYNCHRONOUS = $8242;

type
  TMatrix4f = array[0..15] of GLfloat;

  // OpenGL Extension Function/Procedure Types (keeping your existing ones)
  TglGenVertexArrays = procedure(n: GLsizei; arrays: PGLuint); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglBindVertexArray = procedure(varray: GLuint); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglDeleteVertexArrays = procedure(n: GLsizei; arrays: PGLuint); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglGenBuffers = procedure(n: GLsizei; buffers: PGLuint); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglBindBuffer = procedure(target: GLenum; buffer: GLuint); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglBufferData = procedure(target: GLenum; size: GLsizeiptr; data: Pointer; usage: GLenum); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglDeleteBuffers = procedure(n: GLsizei; buffers: PGLuint); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglVertexAttribPointer = procedure(index: GLuint; size: GLint; type_: GLenum; normalized: GLboolean; stride: GLsizei; pointer: Pointer); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglEnableVertexAttribArray = procedure(index: GLuint); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglCreateShader = function(shaderType: GLenum): GLuint; {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglShaderSource = procedure(shader: GLuint; count: GLsizei; string_: PPChar; length: PGLint); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglCompileShader = procedure(shader: GLuint); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglGetShaderiv = procedure(shader: GLuint; pname: GLenum; params: PGLint); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglGetShaderInfoLog = procedure(shader: GLuint; maxLength: GLsizei; length: PGLsizei; infoLog: PChar); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglCreateProgram = function: GLuint; {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglAttachShader = procedure(program_: GLuint; shader: GLuint); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglLinkProgram = procedure(program_: GLuint); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglGetProgramiv = procedure(program_: GLuint; pname: GLenum; params: PGLint); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglGetProgramInfoLog = procedure(program_: GLuint; maxLength: GLsizei; length: PGLsizei; infoLog: PChar); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglDeleteShader = procedure(shader: GLuint); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglUseProgram = procedure(program_: GLuint); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglGetUniformLocation = function(program_: GLuint; name: PChar): GLint; {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglUniformMatrix4fv = procedure(location: GLint; count: GLsizei; transpose: GLboolean; value: PGLfloat); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglUniform3f = procedure(location: GLint; v0, v1, v2: GLfloat); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglDeleteProgram = procedure(program_: GLuint); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}

  // Add OpenGL 4.3+ Debug callback support
  TDebugProc = procedure(source: GLenum; type_: GLenum; id: GLuint; severity: GLenum;
                         length: GLsizei; message: PChar; userParam: Pointer); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
  TglDebugMessageCallback = procedure(callback: TDebugProc; userParam: Pointer); {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}

var
  window: PSDL_Window;
  context: TSDL_GLContext;
  running: Boolean;
  event: TSDL_Event;

  // 3D Cube vertices with colors (position + color)
  cubeVertices: array[0..215] of GLfloat = (
    // Front face (red)
    -1.0, -1.0,  1.0,   1.0, 0.0, 0.0,
     1.0, -1.0,  1.0,   1.0, 0.0, 0.0,
     1.0,  1.0,  1.0,   1.0, 0.0, 0.0,
     1.0,  1.0,  1.0,   1.0, 0.0, 0.0,
    -1.0,  1.0,  1.0,   1.0, 0.0, 0.0,
    -1.0, -1.0,  1.0,   1.0, 0.0, 0.0,

    // Back face (green)
    -1.0, -1.0, -1.0,   0.0, 1.0, 0.0,
    -1.0,  1.0, -1.0,   0.0, 1.0, 0.0,
     1.0,  1.0, -1.0,   0.0, 1.0, 0.0,
     1.0,  1.0, -1.0,   0.0, 1.0, 0.0,
     1.0, -1.0, -1.0,   0.0, 1.0, 0.0,
    -1.0, -1.0, -1.0,   0.0, 1.0, 0.0,

    // Left face (blue)
    -1.0,  1.0,  1.0,   0.0, 0.0, 1.0,
    -1.0,  1.0, -1.0,   0.0, 0.0, 1.0,
    -1.0, -1.0, -1.0,   0.0, 0.0, 1.0,
    -1.0, -1.0, -1.0,   0.0, 0.0, 1.0,
    -1.0, -1.0,  1.0,   0.0, 0.0, 1.0,
    -1.0,  1.0,  1.0,   0.0, 0.0, 1.0,

    // Right face (yellow)
     1.0,  1.0,  1.0,  1.0, 1.0, 0.0,
     1.0, -1.0, -1.0,  1.0, 1.0, 0.0,
     1.0,  1.0, -1.0,  1.0, 1.0, 0.0,
     1.0, -1.0, -1.0,  1.0, 1.0, 0.0,
     1.0,  1.0,  1.0,  1.0, 1.0, 0.0,
     1.0, -1.0,  1.0,  1.0, 1.0, 0.0,

    // Bottom face (magenta)
    -1.0, -1.0, -1.0,  1.0, 0.0, 1.0,
     1.0, -1.0, -1.0,  1.0, 0.0, 1.0,
     1.0, -1.0,  1.0,  1.0, 0.0, 1.0,
     1.0, -1.0,  1.0,  1.0, 0.0, 1.0,
    -1.0, -1.0,  1.0,  1.0, 0.0, 1.0,
    -1.0, -1.0, -1.0,  1.0, 0.0, 1.0,

    // Top face (cyan)
    -1.0,  1.0, -1.0,  0.0, 1.0, 1.0,
    -1.0,  1.0,  1.0,  0.0, 1.0, 1.0,
     1.0,  1.0,  1.0,  0.0, 1.0, 1.0,
     1.0,  1.0,  1.0,  0.0, 1.0, 1.0,
     1.0,  1.0, -1.0,  0.0, 1.0, 1.0,
    -1.0,  1.0, -1.0,  0.0, 1.0, 1.0
  );

  VBO, VAO: GLuint;
  shaderProgram: GLuint;
  modelLoc, viewLoc, projLoc, lightPosLoc, viewPosLoc: GLint;

  rotationX, rotationY: GLfloat;
  cameraAngle, cameraRadius: GLfloat;

  glGenVertexArrays: TglGenVertexArrays;
  glBindVertexArray: TglBindVertexArray;
  glDeleteVertexArrays: TglDeleteVertexArrays;
  glGenBuffers: TglGenBuffers;
  glBindBuffer: TglBindBuffer;
  glBufferData: TglBufferData;
  glDeleteBuffers: TglDeleteBuffers;
  glVertexAttribPointer: TglVertexAttribPointer;
  glEnableVertexAttribArray: TglEnableVertexAttribArray;
  glCreateShader: TglCreateShader;
  glShaderSource: TglShaderSource;
  glCompileShader: TglCompileShader;
  glGetShaderiv: TglGetShaderiv;
  glGetShaderInfoLog: TglGetShaderInfoLog;
  glCreateProgram: TglCreateProgram;
  glAttachShader: TglAttachShader;
  glLinkProgram: TglLinkProgram;
  glGetProgramiv: TglGetProgramiv;
  glGetProgramInfoLog: TglGetProgramInfoLog;
  glDeleteShader: TglDeleteShader;
  glUseProgram: TglUseProgram;
  glGetUniformLocation: TglGetUniformLocation;
  glUniformMatrix4fv: TglUniformMatrix4fv;
  glUniform3f: TglUniform3f;
  glDeleteProgram: TglDeleteProgram;
  glDebugMessageCallback: TglDebugMessageCallback;

// OpenGL Debug Callback for 4.3+
procedure GLDebugCallback(source: GLenum; type_: GLenum; id: GLuint; severity: GLenum;
                          length: GLsizei; message: PChar; userParam: Pointer);
                          {$IFDEF WINDOWS}stdcall;{$ELSE}cdecl;{$ENDIF}
var
  severityStr: string;
begin
  case severity of
    $9146: severityStr := 'HIGH';      // GL_DEBUG_SEVERITY_HIGH
    $9147: severityStr := 'MEDIUM';    // GL_DEBUG_SEVERITY_MEDIUM
    $9148: severityStr := 'LOW';       // GL_DEBUG_SEVERITY_LOW
    $826B: severityStr := 'INFO';      // GL_DEBUG_SEVERITY_NOTIFICATION
  else
    severityStr := 'UNKNOWN';
  end;

  // Only log non-notification messages in release mode
  if severity <> $826B then
    WriteLn('[OpenGL Debug ', severityStr, '] ', message);
end;

procedure LoadOpenGLExtensions;
begin
  glGenVertexArrays := TglGenVertexArrays(SDL_GL_GetProcAddress('glGenVertexArrays'));
  glBindVertexArray := TglBindVertexArray(SDL_GL_GetProcAddress('glBindVertexArray'));
  glDeleteVertexArrays := TglDeleteVertexArrays(SDL_GL_GetProcAddress('glDeleteVertexArrays'));
  glGenBuffers := TglGenBuffers(SDL_GL_GetProcAddress('glGenBuffers'));
  glBindBuffer := TglBindBuffer(SDL_GL_GetProcAddress('glBindBuffer'));
  glBufferData := TglBufferData(SDL_GL_GetProcAddress('glBufferData'));
  glDeleteBuffers := TglDeleteBuffers(SDL_GL_GetProcAddress('glDeleteBuffers'));
  glVertexAttribPointer := TglVertexAttribPointer(SDL_GL_GetProcAddress('glVertexAttribPointer'));
  glEnableVertexAttribArray := TglEnableVertexAttribArray(SDL_GL_GetProcAddress('glEnableVertexAttribArray'));
  glCreateShader := TglCreateShader(SDL_GL_GetProcAddress('glCreateShader'));
  glShaderSource := TglShaderSource(SDL_GL_GetProcAddress('glShaderSource'));
  glCompileShader := TglCompileShader(SDL_GL_GetProcAddress('glCompileShader'));
  glGetShaderiv := TglGetShaderiv(SDL_GL_GetProcAddress('glGetShaderiv'));
  glGetShaderInfoLog := TglGetShaderInfoLog(SDL_GL_GetProcAddress('glGetShaderInfoLog'));
  glCreateProgram := TglCreateProgram(SDL_GL_GetProcAddress('glCreateProgram'));
  glAttachShader := TglAttachShader(SDL_GL_GetProcAddress('glAttachShader'));
  glLinkProgram := TglLinkProgram(SDL_GL_GetProcAddress('glLinkProgram'));
  glGetProgramiv := TglGetProgramiv(SDL_GL_GetProcAddress('glGetProgramiv'));
  glGetProgramInfoLog := TglGetProgramInfoLog(SDL_GL_GetProcAddress('glGetProgramInfoLog'));
  glDeleteShader := TglDeleteShader(SDL_GL_GetProcAddress('glDeleteShader'));
  glUseProgram := TglUseProgram(SDL_GL_GetProcAddress('glUseProgram'));
  glGetUniformLocation := TglGetUniformLocation(SDL_GL_GetProcAddress('glGetUniformLocation'));
  glUniformMatrix4fv := TglUniformMatrix4fv(SDL_GL_GetProcAddress('glUniformMatrix4fv'));
  glUniform3f := TglUniform3f(SDL_GL_GetProcAddress('glUniform3f'));
  glDeleteProgram := TglDeleteProgram(SDL_GL_GetProcAddress('glDeleteProgram'));

  // Try to load debug callback (OpenGL 4.3+)
  glDebugMessageCallback := TglDebugMessageCallback(SDL_GL_GetProcAddress('glDebugMessageCallback'));

  if not Assigned(glGenVertexArrays) then
  begin
    WriteLn('Failed to load glGenVertexArrays - OpenGL 3.0+ required');
    Halt(1);
  end;

  if not Assigned(glCreateShader) then
  begin
    WriteLn('Failed to load glCreateShader - OpenGL 2.0+ required');
    Halt(1);
  end;

  WriteLn('OpenGL extensions loaded successfully');

  // Enable debug output if available
  if Assigned(glDebugMessageCallback) then
  begin
    glEnable(GL_DEBUG_OUTPUT);
    glEnable(GL_DEBUG_OUTPUT_SYNCHRONOUS);
    glDebugMessageCallback(@GLDebugCallback, nil);
    WriteLn('OpenGL debug callback enabled');
  end;
end;

// Enhanced matrix operations
procedure MatrixIdentity(out m: TMatrix4f);
var i: Integer;
begin
  for i := 0 to 15 do
    m[i] := 0.0;
  m[0] := 1.0; m[5] := 1.0; m[10] := 1.0; m[15] := 1.0;
end;

procedure MatrixPerspective(out m: TMatrix4f; fovy, aspect, zNear, zFar: GLfloat);
var
  f, rangeInv: GLfloat;
begin
  MatrixIdentity(m);
  f := 1.0 / tan(fovy * 0.5);
  rangeInv := 1.0 / (zNear - zFar);

  m[0] := f / aspect;
  m[5] := f;
  m[10] := (zNear + zFar) * rangeInv;
  m[11] := -1.0;
  m[14] := zNear * zFar * rangeInv * 2.0;
  m[15] := 0.0;
end;

procedure MatrixLookAt(out m: TMatrix4f; eyeX, eyeY, eyeZ, centerX, centerY, centerZ, upX, upY, upZ: GLfloat);
var
  fx, fy, fz, rlf, sx, sy, sz, rls, ux, uy, uz: GLfloat;
begin
  fx := centerX - eyeX;
  fy := centerY - eyeY;
  fz := centerZ - eyeZ;

  // Normalize f
  rlf := 1.0 / sqrt(fx*fx + fy*fy + fz*fz);
  fx := fx * rlf;
  fy := fy * rlf;
  fz := fz * rlf;

  // s = f x up
  sx := fy * upZ - fz * upY;
  sy := fz * upX - fx * upZ;
  sz := fx * upY - fy * upX;

  // Normalize s
  rls := 1.0 / sqrt(sx*sx + sy*sy + sz*sz);
  sx := sx * rls;
  sy := sy * rls;
  sz := sz * rls;

  // u = s x f
  ux := sy * fz - sz * fy;
  uy := sz * fx - sx * fz;
  uz := sx * fy - sy * fx;

  m[0] := sx;   m[4] := ux;   m[8] := -fx;  m[12] := 0.0;
  m[1] := sy;   m[5] := uy;   m[9] := -fy;  m[13] := 0.0;
  m[2] := sz;   m[6] := uz;   m[10] := -fz; m[14] := 0.0;
  m[3] := 0.0;  m[7] := 0.0;  m[11] := 0.0; m[15] := 1.0;

  // Apply translation
  m[12] := -(sx * eyeX + sy * eyeY + sz * eyeZ);
  m[13] := -(ux * eyeX + uy * eyeY + uz * eyeZ);
  m[14] := -(-fx * eyeX - fy * eyeY - fz * eyeZ);
end;

procedure MatrixRotationX(out m: TMatrix4f; angle: GLfloat);
var c, s: GLfloat;
begin
  MatrixIdentity(m);
  c := cos(angle);
  s := sin(angle);
  m[5] := c;   m[6] := -s;
  m[9] := s;   m[10] := c;
end;

procedure MatrixRotationY(out m: TMatrix4f; angle: GLfloat);
var c, s: GLfloat;
begin
  MatrixIdentity(m);
  c := cos(angle);
  s := sin(angle);
  m[0] := c;   m[2] := s;
  m[8] := -s;  m[10] := c;
end;

procedure MatrixMultiply(const a, b: TMatrix4f; out result: TMatrix4f);
var
  i, j, k: Integer;
  temp: TMatrix4f;
begin
  for i := 0 to 3 do
    for j := 0 to 3 do
    begin
      temp[i * 4 + j] := 0.0;
      for k := 0 to 3 do
        temp[i * 4 + j] := temp[i * 4 + j] + a[i * 4 + k] * b[k * 4 + j];
    end;
  result := temp;
end;

function CompileShader(shaderType: GLenum; const source: PChar): GLuint;
var
  shader: GLuint;
  success: GLint;
  infoLog: array[0..511] of Char;
begin
  shader := glCreateShader(shaderType);
  glShaderSource(shader, 1, @source, nil);
  glCompileShader(shader);

  glGetShaderiv(shader, GL_COMPILE_STATUS, @success);
  if success = 0 then
  begin
    glGetShaderInfoLog(shader, 512, nil, @infoLog);
    WriteLn('Shader compilation failed: ', infoLog);
    Halt(1);
  end;

  Result := shader;
end;

function CreateShaderProgram: GLuint;
const
  // Updated to GLSL 4.60 for OpenGL 4.6
  vertexShaderSource: PChar =
    '#version 460 core'#10 +
    ''#10 +
    '// Input vertex attributes'#10 +
    'layout (location = 0) in vec3 aPos;'#10 +
    'layout (location = 1) in vec3 aColor;'#10 +
    ''#10 +
    '// Uniform matrices and positions'#10 +
    'uniform mat4 model;'#10 +
    'uniform mat4 view;'#10 +
    'uniform mat4 projection;'#10 +
    'uniform vec3 lightPos;'#10 +
    'uniform vec3 viewPos;'#10 +
    ''#10 +
    '// Output to fragment shader'#10 +
    'out VS_OUT {'#10 +
    '    vec3 FragPos;'#10 +
    '    vec3 Normal;'#10 +
    '    vec3 Color;'#10 +
    '} vs_out;'#10 +
    ''#10 +
    'void main()'#10 +
    '{'#10 +
    '    vs_out.FragPos = vec3(model * vec4(aPos, 1.0));'#10 +
    '    vs_out.Normal = mat3(transpose(inverse(model))) * normalize(aPos);'#10 +
    '    vs_out.Color = aColor;'#10 +
    ''#10 +
    '    gl_Position = projection * view * vec4(vs_out.FragPos, 1.0);'#10 +
    '}';

  fragmentShaderSource: PChar =
    '#version 460 core'#10 +
    ''#10 +
    '// Input from vertex shader'#10 +
    'in VS_OUT {'#10 +
    '    vec3 FragPos;'#10 +
    '    vec3 Normal;'#10 +
    '    vec3 Color;'#10 +
    '} fs_in;'#10 +
    ''#10 +
    '// Uniforms'#10 +
    'uniform vec3 lightPos;'#10 +
    'uniform vec3 viewPos;'#10 +
    ''#10 +
    '// Output'#10 +
    'out vec4 FragColor;'#10 +
    ''#10 +
    '// Constants for lighting'#10 +
    'const float ambientStrength = 0.3;'#10 +
    'const float specularStrength = 0.8;'#10 +
    'const float shininess = 64.0;'#10 +
    ''#10 +
    'void main()'#10 +
    '{'#10 +
    '    vec3 lightColor = vec3(1.0);'#10 +
    '    '#10 +
    '    // Ambient lighting'#10 +
    '    vec3 ambient = ambientStrength * lightColor;'#10 +
    ''#10 +
    '    // Diffuse lighting'#10 +
    '    vec3 norm = normalize(fs_in.Normal);'#10 +
    '    vec3 lightDir = normalize(lightPos - fs_in.FragPos);'#10 +
    '    float diff = max(dot(norm, lightDir), 0.0);'#10 +
    '    vec3 diffuse = diff * lightColor;'#10 +
    ''#10 +
    '    // Specular lighting (Blinn-Phong for better performance)'#10 +
    '    vec3 viewDir = normalize(viewPos - fs_in.FragPos);'#10 +
    '    vec3 halfwayDir = normalize(lightDir + viewDir);'#10 +
    '    float spec = pow(max(dot(norm, halfwayDir), 0.0), shininess);'#10 +
    '    vec3 specular = specularStrength * spec * lightColor;'#10 +
    ''#10 +
    '    // Combine results'#10 +
    '    vec3 result = (ambient + diffuse + specular) * fs_in.Color;'#10 +
    '    '#10 +
    '    // Apply gamma correction (OpenGL 4.6 feature)'#10 +
    '    result = pow(result, vec3(1.0/2.2));'#10 +
    '    '#10 +
    '    FragColor = vec4(result, 1.0);'#10 +
    '}';

var
  vertexShader, fragmentShader, program_: GLuint;
  success: GLint;
  infoLog: array[0..511] of Char;
begin
  vertexShader := CompileShader(GL_VERTEX_SHADER, vertexShaderSource);
  fragmentShader := CompileShader(GL_FRAGMENT_SHADER, fragmentShaderSource);

  program_ := glCreateProgram();
  glAttachShader(program_, vertexShader);
  glAttachShader(program_, fragmentShader);
  glLinkProgram(program_);

  glGetProgramiv(program_, GL_LINK_STATUS, @success);
  if success = 0 then
  begin
    glGetProgramInfoLog(program_, 512, nil, @infoLog);
    WriteLn('Shader program linking failed: ', infoLog);
    Halt(1);
  end;

  glDeleteShader(vertexShader);
  glDeleteShader(fragmentShader);

  Result := program_;
end;

procedure InitOpenGL;
var
  majorVersion, minorVersion: GLint;
begin
  // Get and display the actual OpenGL version
  glGetIntegerv(GL_MAJOR_VERSION, @majorVersion);
  glGetIntegerv(GL_MINOR_VERSION, @minorVersion);
  WriteLn('OpenGL Context Version: ', majorVersion, '.', minorVersion);

  glGenVertexArrays(1, @VAO);
  glBindVertexArray(VAO);

  glGenBuffers(1, @VBO);
  glBindBuffer(GL_ARRAY_BUFFER, VBO);
  glBufferData(GL_ARRAY_BUFFER, SizeOf(cubeVertices), @cubeVertices, GL_STATIC_DRAW);

  // Position attribute
  glVertexAttribPointer(0, 3, GL_FLOAT, GL_FALSE, 6 * SizeOf(GLfloat), nil);
  glEnableVertexAttribArray(0);

  // Color attribute
  glVertexAttribPointer(1, 3, GL_FLOAT, GL_FALSE, 6 * SizeOf(GLfloat), Pointer(3 * SizeOf(GLfloat)));
  glEnableVertexAttribArray(1);

  shaderProgram := CreateShaderProgram();

  modelLoc := glGetUniformLocation(shaderProgram, 'model');
  viewLoc := glGetUniformLocation(shaderProgram, 'view');
  projLoc := glGetUniformLocation(shaderProgram, 'projection');
  lightPosLoc := glGetUniformLocation(shaderProgram, 'lightPos');
  viewPosLoc := glGetUniformLocation(shaderProgram, 'viewPos');

  // Enable depth testing and face culling for true 3D
  glEnable(GL_DEPTH_TEST);
  glEnable(GL_CULL_FACE);
  glCullFace(GL_BACK);
  glFrontFace(GL_CCW);

  // Enable OpenGL 4.6 features
  // Seamless cubemap filtering (if using cubemaps)
  glEnable($884F); // GL_TEXTURE_CUBE_MAP_SEAMLESS

  // Enable MSAA if available
  glEnable(GL_MULTISAMPLE);

  // Initialize camera parameters
  cameraAngle := 0.0;
  cameraRadius := 8.0;
  rotationX := 0.0;
  rotationY := 0.0;

  WriteLn('3D OpenGL initialized successfully');
  WriteLn('OpenGL Vendor: ', PChar(glGetString(GL_VENDOR)));
  WriteLn('OpenGL Renderer: ', PChar(glGetString(GL_RENDERER)));
  WriteLn('OpenGL Version: ', PChar(glGetString(GL_VERSION)));
  WriteLn('GLSL Version: ', PChar(glGetString(GL_SHADING_LANGUAGE_VERSION)));
end;

procedure Render;
var
  model, view, proj, rotX, rotY, temp: TMatrix4f;
  cameraX, cameraY, cameraZ: GLfloat;
  lightX, lightY, lightZ: GLfloat;
begin
  glClear(GL_COLOR_BUFFER_BIT or GL_DEPTH_BUFFER_BIT);

  glUseProgram(shaderProgram);

  // Create model matrix with compound rotations
  MatrixRotationX(rotX, rotationX);
  MatrixRotationY(rotY, rotationY);
  MatrixMultiply(rotY, rotX, model);

  // Create orbiting camera
  cameraX := cos(cameraAngle) * cameraRadius;
  cameraY := sin(cameraAngle * 0.5) * 3.0;
  cameraZ := sin(cameraAngle) * cameraRadius;

  MatrixLookAt(view, cameraX, cameraY, cameraZ, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0);

  // Perspective projection
  MatrixPerspective(proj, DegToRad(45.0), WINDOW_WIDTH / WINDOW_HEIGHT, 0.1, 100.0);

  // Moving light source
  lightX := cos(cameraAngle * 2.0) * 5.0;
  lightY := 4.0;
  lightZ := sin(cameraAngle * 2.0) * 5.0;

  // Set uniforms
  glUniformMatrix4fv(modelLoc, 1, GL_FALSE, @model);
  glUniformMatrix4fv(viewLoc, 1, GL_FALSE, @view);
  glUniformMatrix4fv(projLoc, 1, GL_FALSE, @proj);
  glUniform3f(lightPosLoc, lightX, lightY, lightZ);
  glUniform3f(viewPosLoc, cameraX, cameraY, cameraZ);

  // Draw cube (36 vertices = 12 triangles = 6 faces)
  glBindVertexArray(VAO);
  glDrawArrays(GL_TRIANGLES, 0, 36);

  SDL_GL_SwapWindow(window);
end;

procedure HandleEvents;
begin
  while SDL_PollEvent(@event) <> 0 do
  begin
    case event.type_ of
      SDL_QUITEV:
        running := False;
      SDL_KEYDOWN:
        case event.key.keysym.sym of
          SDLK_ESCAPE, SDLK_q:
            running := False;
          SDLK_SPACE:
            begin
              // Reset camera and rotation
              cameraAngle := 0.0;
              rotationX := 0.0;
              rotationY := 0.0;
            end;
          SDLK_UP:
            cameraRadius := cameraRadius - 0.5;
          SDLK_DOWN:
            cameraRadius := cameraRadius + 0.5;
        end;
    end;
  end;
end;

procedure Cleanup;
begin
  SDL_ShowCursor(SDL_ENABLE);
  glDeleteVertexArrays(1, @VAO);
  glDeleteBuffers(1, @VBO);
  glDeleteProgram(shaderProgram);
  SDL_GL_DeleteContext(context);
  SDL_DestroyWindow(window);
  SDL_Quit;
end;

function InitSDL: Boolean;
var
  displayMode: TSDL_DisplayMode;
  contextFlags: Integer;
begin
  Result := False;

  // Add these lines before SDL_Init
  SDL_SetHint('SDL_HINT_RENDER_DRIVER', 'opengl');
  {$IFDEF WINDOWS}
  SDL_SetHint('SDL_HINT_OPENGL_ES_DRIVER', '0');
  SDL_SetHint('SDL_HINT_RENDER_BATCHING', '1');
  // Force discrete GPU usage
  SDL_SetHint('SDL_HINT_WINDOWS_DPI_AWARENESS', 'permonitorv2');
  SDL_SetHint('SDL_HINT_VIDEO_EXTERNAL_CONTEXT', '0');
  {$ENDIF}

  if SDL_Init(SDL_INIT_VIDEO) < 0 then
  begin
    WriteLn('SDL initialization failed: ', SDL_GetError());
    Exit;
  end;

  if SDL_GetCurrentDisplayMode(0, @displayMode) = 0 then
  begin
    WriteLn('Display resolution: ', displayMode.w, 'x', displayMode.h);
  end;

  // Request OpenGL 4.6 context
  SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 4);
  SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 6);
  SDL_GL_SetAttribute(SDL_GL_CONTEXT_PROFILE_MASK, SDL_GL_CONTEXT_PROFILE_CORE);

  // Enable debug context in debug builds
  {$IFDEF DEBUG}
  contextFlags := SDL_GL_CONTEXT_DEBUG_FLAG;
  SDL_GL_SetAttribute(SDL_GL_CONTEXT_FLAGS, contextFlags);
  {$ENDIF}

  SDL_GL_SetAttribute(SDL_GL_DOUBLEBUFFER, 1);
  SDL_GL_SetAttribute(SDL_GL_DEPTH_SIZE, 24);
  SDL_GL_SetAttribute(SDL_GL_STENCIL_SIZE, 8);

  // Request 4x MSAA
  SDL_GL_SetAttribute(SDL_GL_MULTISAMPLEBUFFERS, 1);
  SDL_GL_SetAttribute(SDL_GL_MULTISAMPLESAMPLES, 4);

  window := SDL_CreateWindow(
    '3D OpenGL 4.6 Cube Demo',
    SDL_WINDOWPOS_UNDEFINED,
    SDL_WINDOWPOS_UNDEFINED,
    WINDOW_WIDTH,
    WINDOW_HEIGHT,
    SDL_WINDOW_OPENGL or SDL_WINDOW_FULLSCREEN_DESKTOP
  );

  if window = nil then
  begin
    WriteLn('Window creation failed: ', SDL_GetError());
    SDL_Quit;
    Exit;
  end;

  context := SDL_GL_CreateContext(window);
  if context = nil then
  begin
    WriteLn('OpenGL context creation failed: ', SDL_GetError());
    WriteLn('Note: OpenGL 4.6 may not be supported on your system.');
    WriteLn('Trying to fall back to lower version...');

    // Try fallback to OpenGL 4.5
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 4);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 5);
    context := SDL_GL_CreateContext(window);

    if context = nil then
    begin
      // Try fallback to OpenGL 4.0
      SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 4);
      SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 0);
      context := SDL_GL_CreateContext(window);

      if context = nil then
      begin
        WriteLn('Failed to create any OpenGL 4.x context');
        SDL_DestroyWindow(window);
        SDL_Quit;
        Exit;
      end;
    end;
  end;

  LoadOpenGLExtensions;
  SDL_GL_SetSwapInterval(1); // Enable VSync

  Result := True;
end;

var
  lastTime, currentTime: UInt32;
  deltaTime: Single;

begin
  WriteLn('3D OpenGL 4.6 Cube Demo');
  WriteLn('Controls:');
  WriteLn('  ESC/Q - Quit');
  WriteLn('  SPACE - Reset view');
  WriteLn('  UP/DOWN - Zoom in/out');

  if not InitSDL then
  begin
    WriteLn('Failed to initialize SDL');
    Halt(1);
  end;

  SDL_ShowCursor(SDL_DISABLE);
  InitOpenGL;

  glClearColor(0.1, 0.1, 0.2, 1.0);

  running := True;
  lastTime := SDL_GetTicks();

  while running do
  begin
    currentTime := SDL_GetTicks();
    deltaTime := (currentTime - lastTime) / 1000.0;
    lastTime := currentTime;

    // Update rotations and camera
    rotationX := rotationX + deltaTime * 0.8;
    rotationY := rotationY + deltaTime * 1.2;
    cameraAngle := cameraAngle + deltaTime * 0.5;

    // Wrap angles
    if rotationX > 2 * Pi then rotationX := rotationX - 2 * Pi;
    if rotationY > 2 * Pi then rotationY := rotationY - 2 * Pi;
    if cameraAngle > 2 * Pi then cameraAngle := cameraAngle - 2 * Pi;

    // Clamp camera radius
    if cameraRadius < 2.0 then cameraRadius := 2.0;
    if cameraRadius > 20.0 then cameraRadius := 20.0;

    HandleEvents;
    Render;

    SDL_Delay(1);
  end;

  Cleanup;
  WriteLn('3D Demo terminated');
  ReadLn();
end.
