use ExtUtils::MakeMaker;


WriteMakefile( NAME => 'Flux::Vertex',
	       INC=>$inc,
	       CCFLAGS=>$ccflags,
	       LIBS=>$libs,
	       MYEXTLIB=>$libflux,
	       OBJECT => '$(BASEEXT)$(OBJ_EXT)'
	       );

