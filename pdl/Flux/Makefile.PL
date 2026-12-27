use ExtUtils::MakeMaker;


WriteMakefile( NAME => 'Flux',
	       DIR => [qw/ Core World Fluxon Vertex Concentration /],
	       INC => join(" ",map { "-I$_"} @inc),
	       CCFLAGS=>$ccflags,
	       LIBS=>$libs,
	       MYEXTLIB=>$libflux,
	       OBJECT => '$(BASEEXT)$(OBJ_EXT)'
	       );
