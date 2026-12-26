use ExtUtils::MakeMaker;

WriteMakefile( NAME => 'Flux::World',
	       INC=>$inc,
	       CCFLAGS=>$ccflags,
	       LIBS=>$libs,
	       MYEXTLIB=>$libflux,
	       OBJECT => '$(BASEEXT)$(OBJ_EXT)'
	       );
