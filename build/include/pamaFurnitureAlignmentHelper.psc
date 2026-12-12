Scriptname pamaFurnitureAlignmentHelper extends ObjectReference  
{Created by Pamatronic - Can Be attached To furnitures to correct FNIS misalignment}

float property EntryPointOffset_X Auto
float property EntryPointOffset_Y Auto
float property EntryPointOffset_Rotation Auto

Actor Victim
int maxIterator

Event OnActivate(ObjectReference akActionRef)
	if ((akActionRef as actor).getSitState()!=4) || akActionRef != game.getPlayer()
		Victim=akActionref as Actor
		maxIterator=0	
		RegisterForSingleUpdate(0.1)
	endIf
EndEvent

Event OnUpdate()
	if (Victim.getPositionX()!=translateLocal(EntryPointOffset_X, EntryPointOffset_Y, true) || Victim.getPositionY()!=translateLocal(EntryPointOffset_X, EntryPointOffset_Y, false)) && victim.getSitstate()==3 && maxIterator <=15
		Victim.translateTo(translateLocal(EntryPointOffset_X, EntryPointOffset_Y, true), translateLocal(EntryPointOffset_X, EntryPointOffset_Y, false), Z, self.getAngleX(), self.getAngleY(), self.getAngleZ()+EntryPointOffset_Rotation, 50.0, 0.0)
		maxIterator+=1
		RegisterForSingleUpdate(0.5)
	else
		victim=none
	endIf
EndEvent

float Function translateLocal(float OffsetX, float OffsetY, bool XorY)
	;XorY=true >> calculate x offset / XorY=true >> calculate y offset
	float tmpRotation =self.getAngleZ()+(90.0)

	if XorY
		return X+(math.sin(tmpRotation)*OffsetX)+ (math.cos(tmpRotation)*OffsetY)	
	else
		return Y+(math.sin(tmpRotation)*-(OffsetY))+ (math.cos(tmpRotation)*OffsetX)	
	EndIf
EndFunction

		

	