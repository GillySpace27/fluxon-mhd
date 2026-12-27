use ExtUtils::MakeMaker;

WriteMakefile( NAME => 'Flux::Fluxon',
	       INC=>$inc,
	       CCFLAGS=>$ccflags,
	       LIBS=>$libs,
	       MYEXTLIB=>$libflux,
	       OBJECT => '$(BASEEXT)$(OBJ_EXT)'
	       );
